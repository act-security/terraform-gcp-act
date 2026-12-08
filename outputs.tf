output "service_account_email" {
  description = "Email of the created service account. Provide this to Act Security to complete the connection setup."
  value       = google_service_account.act_scanner.email
}

output "audit_logs_region" {
  description = "Region the audit-log topic's message storage is pinned to; null when unpinned or when permission_groups has no admin_activity_logs. Registration on Act's side takes it alongside the subscription."
  value       = local.audit_logs_enabled && local.audit_logs_region != "" ? local.audit_logs_region : null
}

output "audit_logs_subscription" {
  description = "Pub/Sub subscription Act pulls Cloud Audit Logs from. Provide this to Act Security when permission_groups has admin_activity_logs; null otherwise."
  value       = local.audit_logs_enabled ? "projects/${local.audit_logs_project_id}/subscriptions/${google_pubsub_subscription.audit_logs[0].name}" : null
}
