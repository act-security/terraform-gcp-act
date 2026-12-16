resource "google_project_service" "required_apis" {
  for_each = toset(concat(local.bootstrap_apis, local.data_plane_apis))

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_service_account" "act_scanner" {
  account_id   = var.service_account_id
  display_name = "Act Security Scanner"
  description  = "Service account used by Act Security to scan cloud resources (deployment ${local.deployment_version})"
  project      = var.project_id

  lifecycle {
    ignore_changes = [display_name, description]

    precondition {
      condition     = !local.audit_logs_enabled || local.is_org_scope
      error_message = "permission_groups.admin_activity_logs requires organization_id: the log sink is created at the organization node."
    }
  }
}

resource "google_project_iam_member" "project_scope_roles" {
  for_each = local.is_project_scope ? toset(local.project_scope_roles) : toset([])
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.act_scanner.email}"
}

resource "google_organization_iam_member" "org_scope_roles" {
  for_each = local.is_org_scope ? toset(local.org_scope_roles) : toset([])
  org_id   = local.organization_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.act_scanner.email}"
}

resource "google_project_iam_custom_role" "act_security_custom" {
  count       = local.is_project_scope && local.has_custom_role ? 1 : 0
  project     = var.project_id
  role_id     = local.custom_role_id
  title       = local.custom_role_metadata.title
  description = local.custom_role_metadata.description
  stage       = local.custom_role_metadata.stage
  permissions = coalescelist(local.custom_role_permissions, ["resourcemanager.projects.get"])
}

resource "google_project_iam_member" "act_security_custom_binding" {
  count   = local.is_project_scope && local.has_custom_role ? 1 : 0
  project = var.project_id
  role    = google_project_iam_custom_role.act_security_custom[0].id
  member  = "serviceAccount:${google_service_account.act_scanner.email}"
}

resource "google_organization_iam_custom_role" "act_security_custom" {
  count       = local.is_org_scope && local.has_custom_role ? 1 : 0
  org_id      = local.organization_id
  role_id     = local.custom_role_id
  title       = local.custom_role_metadata.title
  description = local.custom_role_metadata.description
  stage       = local.custom_role_metadata.stage
  permissions = coalescelist(local.custom_role_permissions, ["resourcemanager.projects.get"])
}

resource "google_organization_iam_member" "act_security_custom_binding" {
  count  = local.is_org_scope && local.has_custom_role ? 1 : 0
  org_id = local.organization_id
  role   = google_organization_iam_custom_role.act_security_custom[0].id
  member = "serviceAccount:${google_service_account.act_scanner.email}"
}

resource "google_service_account_iam_member" "workload_identity_user" {
  service_account_id = google_service_account.act_scanner.name
  role               = "roles/iam.workloadIdentityUser"
  member             = var.act_principal

  lifecycle {
    precondition {
      condition = (
        startswith(var.act_principal, "principal://")
        ? var.external_id == null ? true : endswith(var.act_principal, "/subject/${lower(var.external_id)}")
        : can(regex("/workloadIdentityPools/act-${local.connector_suffix}/", var.act_principal))
      )
      error_message = "act_principal names a different external ID than external_id. Use the principal and external_id Act issued for this connector."
    }
  }

  depends_on = [google_project_service.required_apis]
}

resource "google_project_service" "monitoring" {
  count              = local.audit_logs_enabled ? 1 : 0
  project            = local.audit_logs_project_id
  service            = local.admin_activity_api
  disable_on_destroy = false
}

resource "google_pubsub_topic" "audit_logs" {
  count   = local.audit_logs_enabled ? 1 : 0
  project = local.audit_logs_project_id
  name    = "${local.audit_logs_topic}${local.audit_logs_name_suffix}"

  dynamic "message_storage_policy" {
    for_each = local.audit_logs_region == "" ? [] : [local.audit_logs_region]
    content {
      allowed_persistence_regions = [message_storage_policy.value]
    }
  }
  depends_on = [google_project_service.required_apis]
}

resource "google_pubsub_subscription" "audit_logs" {
  count                      = local.audit_logs_enabled ? 1 : 0
  project                    = local.audit_logs_project_id
  name                       = "${local.audit_logs_subscription}${local.audit_logs_name_suffix}"
  topic                      = google_pubsub_topic.audit_logs[0].id
  ack_deadline_seconds       = local.audit_logs_ack_deadline_seconds
  message_retention_duration = "604800s"

  expiration_policy {
    ttl = ""
  }
}

resource "google_logging_organization_sink" "audit_logs" {
  count            = local.audit_logs_enabled ? 1 : 0
  name             = "${local.audit_logs_sink}${local.audit_logs_name_suffix}"
  org_id           = local.organization_id
  destination      = "pubsub.googleapis.com/${google_pubsub_topic.audit_logs[0].id}"
  filter           = local.audit_logs_sink_filter
  include_children = true

  depends_on = [google_project_service.required_apis]
}

resource "google_pubsub_topic_iam_member" "audit_logs_sink_writer" {
  count   = local.audit_logs_enabled ? 1 : 0
  project = local.audit_logs_project_id
  topic   = google_pubsub_topic.audit_logs[0].name
  role    = "roles/pubsub.publisher"
  member  = google_logging_organization_sink.audit_logs[0].writer_identity
}

resource "google_pubsub_subscription_iam_member" "audit_logs_act_subscriber" {
  count        = local.audit_logs_enabled ? 1 : 0
  project      = local.audit_logs_project_id
  subscription = google_pubsub_subscription.audit_logs[0].name
  role         = local.admin_activity_roles.subscription
  member       = "serviceAccount:${google_service_account.act_scanner.email}"
}

resource "google_project_iam_member" "audit_logs_monitoring_viewer" {
  count   = local.audit_logs_enabled ? 1 : 0
  project = local.audit_logs_project_id
  role    = local.admin_activity_roles.logs_project
  member  = "serviceAccount:${google_service_account.act_scanner.email}"

  depends_on = [google_project_service.monitoring]
}

resource "google_organization_iam_member" "audit_logs_logging_viewer" {
  count  = local.audit_logs_enabled ? 1 : 0
  org_id = local.organization_id
  role   = local.admin_activity_roles.organization
  member = "serviceAccount:${google_service_account.act_scanner.email}"
}

resource "google_organization_iam_member" "audit_logs_private_log_viewer" {
  count  = local.audit_logs_enabled && local.data_access_logs ? 1 : 0
  org_id = local.organization_id
  role   = local.data_access_roles.organization
  member = "serviceAccount:${google_service_account.act_scanner.email}"
}

resource "terraform_data" "connector_ready" {
  input = {
    service_account_email   = google_service_account.act_scanner.email
    audit_logs_region       = local.audit_logs_enabled && local.audit_logs_region != "" ? local.audit_logs_region : null
    audit_logs_subscription = local.audit_logs_enabled ? "projects/${local.audit_logs_project_id}/subscriptions/${google_pubsub_subscription.audit_logs[0].name}" : null
  }

  depends_on = [
    google_project_service.required_apis,
    google_project_iam_member.project_scope_roles,
    google_organization_iam_member.org_scope_roles,
    google_project_iam_member.act_security_custom_binding,
    google_organization_iam_member.act_security_custom_binding,
    google_service_account_iam_member.workload_identity_user,
    google_logging_organization_sink.audit_logs,
    google_pubsub_topic_iam_member.audit_logs_sink_writer,
    google_pubsub_subscription_iam_member.audit_logs_act_subscriber,
    google_project_iam_member.audit_logs_monitoring_viewer,
    google_organization_iam_member.audit_logs_logging_viewer,
    google_organization_iam_member.audit_logs_private_log_viewer,
  ]
}
