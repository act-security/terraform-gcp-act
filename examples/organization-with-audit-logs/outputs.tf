output "service_account_email" {
  description = "Email of the scanner service account, to register with Act."
  value       = module.act.service_account_email
}

output "audit_logs_subscription" {
  description = "Pub/Sub subscription to register with Act."
  value       = module.act.audit_logs_subscription
}

output "audit_logs_region" {
  description = "Region of the audit-log topic, to register with Act alongside the subscription."
  value       = module.act.audit_logs_region
}
