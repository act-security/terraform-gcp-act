output "service_account_email" {
  description = "Email of the created service account. Provide this to Act Security to complete the connection setup."
  value       = google_service_account.act_scanner.email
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

output "audit_logs_region" {
  description = "Region the audit-log topic's message storage is pinned to; null when unpinned or when permission_groups has no admin_activity_logs. Registration on Act's side takes it alongside the subscription."
  value       = local.audit_logs_enabled && local.audit_logs_region != "" ? local.audit_logs_region : null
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

output "audit_logs_subscription" {
  description = "Pub/Sub subscription Act pulls Cloud Audit Logs from. Provide this to Act Security when permission_groups has admin_activity_logs; null otherwise."
  value       = local.audit_logs_enabled ? "projects/${local.audit_logs_project_id}/subscriptions/${google_pubsub_subscription.audit_logs[0].name}" : null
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

output "deployment_version" {
  description = "The Act deployment version this release grants, stamped on the scanner service account's description."
  value       = local.deployment_version
}

output "permissions_hash" {
  description = "SHA-256 over the permission files of this release. Compare it across versions to see whether an upgrade changes what Act can read."
  value       = local.permissions_hash
}
