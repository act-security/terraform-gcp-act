output "project_role_id" {
  description = "Role ID of the project custom role, null at organization scope."
  value       = one(google_project_iam_custom_role.act_security_custom[*].role_id)
}

output "organization_role_id" {
  description = "Role ID of the organization custom role, null at project scope."
  value       = one(google_organization_iam_custom_role.act_security_custom[*].role_id)
}

output "permissions_hash" {
  description = "SHA-256 over the fixture's permission files."
  value       = local.permissions_hash
}
