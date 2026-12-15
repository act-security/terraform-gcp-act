output "service_account_email" {
  description = "Email of the scanner service account, to register with Act."
  value       = module.act.service_account_email
}
