mock_provider "google" {}

variables {
  project_id         = "act-host-project"
  act_principal      = "principalSet://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-0f1e2d3c4b5a/attribute.aws_role/act-gcp-scanner"
  service_account_id = "act-0f1e2d3c4b5a"
  connector_id       = "0f1e2d3c-4b5a-6978-8695-a4b3c2d1e0f9"
}

run "project_scope_addresses" {
  command = plan

  assert {
    condition = toset(keys(google_project_service.required_apis)) == toset([
      "iam.googleapis.com", "iamcredentials.googleapis.com", "cloudresourcemanager.googleapis.com", "serviceusage.googleapis.com",
      "cloudasset.googleapis.com", "accesscontextmanager.googleapis.com", "cloudidentity.googleapis.com", "compute.googleapis.com",
      "container.googleapis.com", "dns.googleapis.com", "storage.googleapis.com", "bigquery.googleapis.com", "logging.googleapis.com",
      "sqladmin.googleapis.com", "alloydb.googleapis.com", "spanner.googleapis.com", "redis.googleapis.com", "pubsub.googleapis.com",
      "secretmanager.googleapis.com", "cloudkms.googleapis.com", "artifactregistry.googleapis.com", "cloudfunctions.googleapis.com",
      "run.googleapis.com", "vpcaccess.googleapis.com", "recommender.googleapis.com", "policyanalyzer.googleapis.com", "orgpolicy.googleapis.com",
    ])
    error_message = "Project scope enables the bootstrap and data-plane APIs, and not the organization-only API."
  }

  assert {
    condition = toset(keys(google_project_iam_member.project_scope_roles)) == toset([
      "roles/viewer", "roles/iam.securityReviewer", "roles/cloudasset.viewer", "roles/serviceusage.serviceUsageViewer",
      "roles/logging.privateLogViewer", "roles/resourcemanager.tagViewer", "roles/container.viewer", "roles/recommender.viewer",
      "roles/iam.workloadIdentityPoolViewer", "roles/policyanalyzer.activityAnalysisViewer", "roles/cloudaicompanion.codeRepositoryIndexesViewer",
    ])
    error_message = "Project scope binds the project roles, keyed by role."
  }

  assert {
    condition     = length(google_organization_iam_member.org_scope_roles) == 0 && length(google_organization_iam_custom_role.act_security_custom) == 0 && length(google_organization_iam_member.act_security_custom_binding) == 0
    error_message = "Project scope creates nothing at the organization."
  }

  assert {
    condition     = length(google_project_iam_custom_role.act_security_custom) == 0 && length(google_project_iam_member.act_security_custom_binding) == 0
    error_message = "No custom role exists while the permissions file lists no permissions."
  }

  assert {
    condition     = google_service_account.act_scanner.account_id == "act-0f1e2d3c4b5a" && google_service_account_iam_member.workload_identity_user.role == "roles/iam.workloadIdentityUser"
    error_message = "The service account and its workload identity binding exist at their original addresses."
  }

  assert {
    condition = alltrue([
      length(google_project_service.monitoring) == 0, length(google_pubsub_topic.audit_logs) == 0, length(google_pubsub_subscription.audit_logs) == 0,
      length(google_logging_organization_sink.audit_logs) == 0, length(google_pubsub_topic_iam_member.audit_logs_sink_writer) == 0,
      length(google_pubsub_subscription_iam_member.audit_logs_act_subscriber) == 0, length(google_project_iam_member.audit_logs_monitoring_viewer) == 0,
      length(google_organization_iam_member.audit_logs_logging_viewer) == 0, length(google_organization_iam_member.audit_logs_private_log_viewer) == 0,
    ])
    error_message = "Project scope has no audit-log resources."
  }
}

run "organization_scope_addresses" {
  command = plan

  variables {
    organization_id = "123456789012"
  }

  assert {
    condition = toset(keys(google_project_service.required_apis)) == toset([
      "iam.googleapis.com", "iamcredentials.googleapis.com", "cloudresourcemanager.googleapis.com", "serviceusage.googleapis.com",
      "cloudasset.googleapis.com", "accesscontextmanager.googleapis.com", "cloudidentity.googleapis.com", "compute.googleapis.com",
      "container.googleapis.com", "dns.googleapis.com", "storage.googleapis.com", "bigquery.googleapis.com", "logging.googleapis.com",
      "sqladmin.googleapis.com", "alloydb.googleapis.com", "spanner.googleapis.com", "redis.googleapis.com", "pubsub.googleapis.com",
      "secretmanager.googleapis.com", "cloudkms.googleapis.com", "artifactregistry.googleapis.com", "cloudfunctions.googleapis.com",
      "run.googleapis.com", "vpcaccess.googleapis.com", "recommender.googleapis.com", "policyanalyzer.googleapis.com", "orgpolicy.googleapis.com",
      "admin.googleapis.com",
    ])
    error_message = "Organization scope also enables the Admin SDK API."
  }

  assert {
    condition = toset(keys(google_organization_iam_member.org_scope_roles)) == toset([
      "roles/viewer", "roles/browser", "roles/cloudasset.viewer", "roles/iam.securityReviewer", "roles/serviceusage.serviceUsageViewer",
      "roles/policyanalyzer.activityAnalysisViewer", "roles/cloudaicompanion.codeRepositoryIndexesViewer",
    ])
    error_message = "Organization scope binds the organization roles, keyed by role."
  }

  assert {
    condition     = length(google_project_iam_member.project_scope_roles) == 0 && length(google_project_iam_custom_role.act_security_custom) == 0 && length(google_project_iam_member.act_security_custom_binding) == 0
    error_message = "Organization scope binds no project roles."
  }

  assert {
    condition     = length(google_organization_iam_custom_role.act_security_custom) == 0 && length(google_organization_iam_member.act_security_custom_binding) == 0
    error_message = "No custom role exists while the permissions file lists no permissions."
  }

  assert {
    condition = alltrue([
      length(google_project_service.monitoring) == 0, length(google_pubsub_topic.audit_logs) == 0, length(google_logging_organization_sink.audit_logs) == 0,
      length(google_organization_iam_member.audit_logs_logging_viewer) == 0, length(google_organization_iam_member.audit_logs_private_log_viewer) == 0,
    ])
    error_message = "Organization scope without admin_activity_logs has no audit-log resources."
  }
}

run "admin_activity_logs_addresses" {
  command = plan

  variables {
    organization_id   = "123456789012"
    permission_groups = { access_map = {}, admin_activity_logs = {} }
  }

  assert {
    condition = alltrue([
      length(google_project_service.monitoring) == 1, length(google_pubsub_topic.audit_logs) == 1, length(google_pubsub_subscription.audit_logs) == 1,
      length(google_logging_organization_sink.audit_logs) == 1, length(google_pubsub_topic_iam_member.audit_logs_sink_writer) == 1,
      length(google_pubsub_subscription_iam_member.audit_logs_act_subscriber) == 1, length(google_project_iam_member.audit_logs_monitoring_viewer) == 1,
      length(google_organization_iam_member.audit_logs_logging_viewer) == 1,
    ])
    error_message = "admin_activity_logs creates the monitoring API, topic, subscription, sink and four grants, one each."
  }

  assert {
    condition = alltrue([
      google_project_iam_member.audit_logs_monitoring_viewer[0].role == "roles/monitoring.viewer",
      google_organization_iam_member.audit_logs_logging_viewer[0].role == "roles/logging.viewer",
      google_pubsub_topic_iam_member.audit_logs_sink_writer[0].role == "roles/pubsub.publisher",
      google_pubsub_subscription_iam_member.audit_logs_act_subscriber[0].role == "roles/pubsub.subscriber",
    ])
    error_message = "The audit-log grants keep their roles."
  }

  assert {
    condition     = length(google_organization_iam_member.audit_logs_private_log_viewer) == 0
    error_message = "admin_activity_logs alone does not grant the private log viewer."
  }

  assert {
    condition     = google_pubsub_subscription.audit_logs[0].ack_deadline_seconds == 300 && google_pubsub_subscription.audit_logs[0].message_retention_duration == "604800s"
    error_message = "The subscription keeps its acknowledgement deadline and retention."
  }
}

run "data_access_logs_addresses" {
  command = plan

  variables {
    organization_id   = "123456789012"
    permission_groups = { access_map = {}, admin_activity_logs = {}, data_access_logs = {} }
  }

  assert {
    condition = alltrue([
      length(google_project_service.monitoring) == 1, length(google_pubsub_topic.audit_logs) == 1, length(google_pubsub_subscription.audit_logs) == 1,
      length(google_logging_organization_sink.audit_logs) == 1, length(google_pubsub_topic_iam_member.audit_logs_sink_writer) == 1,
      length(google_pubsub_subscription_iam_member.audit_logs_act_subscriber) == 1, length(google_project_iam_member.audit_logs_monitoring_viewer) == 1,
      length(google_organization_iam_member.audit_logs_logging_viewer) == 1, length(google_organization_iam_member.audit_logs_private_log_viewer) == 1,
    ])
    error_message = "data_access_logs adds only the private log viewer grant to the admin_activity_logs resources."
  }
}

run "legacy_names_keep_the_addresses" {
  command = plan

  variables {
    organization_id         = "123456789012"
    permission_groups       = { access_map = {}, admin_activity_logs = {}, data_access_logs = {} }
    audit_logs_legacy_names = true
  }

  assert {
    condition = alltrue([
      length(google_pubsub_topic.audit_logs) == 1, length(google_pubsub_subscription.audit_logs) == 1, length(google_logging_organization_sink.audit_logs) == 1,
      length(google_organization_iam_member.audit_logs_private_log_viewer) == 1,
    ])
    error_message = "Legacy names change names only, never addresses."
  }
}
