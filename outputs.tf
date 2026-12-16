output "service_account_email" {
  description = "Email of the created service account. Provide this to Act Security to complete the connection setup."
  value       = terraform_data.connector_ready.input.service_account_email
}

output "audit_logs_region" {
  description = "Region the audit-log topic's message storage is pinned to; null when unpinned or when permission_groups has no admin_activity_logs. Registration on Act's side takes it alongside the subscription."
  value       = terraform_data.connector_ready.input.audit_logs_region
}

output "audit_logs_subscription" {
  description = "Pub/Sub subscription Act pulls Cloud Audit Logs from. Provide this to Act Security when permission_groups has admin_activity_logs; null otherwise."
  value       = terraform_data.connector_ready.input.audit_logs_subscription
}

output "deployment_version" {
  description = "The Act deployment version this release grants, stamped on the scanner service account's description."
  value       = local.deployment_version
}

output "permissions_hash" {
  description = "SHA-256 over the permission files of this release. Compare it across versions to see whether an upgrade changes what Act can read."
  value       = local.permissions_hash
}
