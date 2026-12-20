locals {
  permissions_dir = "${path.module}/permissions"
  manifest        = jsondecode(file("${local.permissions_dir}/manifest.json"))

  organization_id  = var.organization_id == null ? "" : var.organization_id
  is_org_scope     = var.organization_id != null
  is_project_scope = !local.is_org_scope

  connector_suffix   = substr(lower(replace(var.connector_id, "-", "")), 0, 12)
  deployment_version = local.manifest.deployment_version
  permissions_hash   = sha256(join("", [for name in sort(fileset(local.permissions_dir, "*.json")) : filesha256("${local.permissions_dir}/${name}")]))

  project_scope_roles = [for entry in jsondecode(file("${local.permissions_dir}/${local.manifest.project_roles_file}")) : entry.role]
  org_scope_roles     = [for entry in jsondecode(file("${local.permissions_dir}/${local.manifest.organization_roles_file}")) : entry.role]
  bootstrap_apis      = jsondecode(file("${local.permissions_dir}/${local.manifest.bootstrap_apis_file}"))
  data_plane_apis = concat(
    jsondecode(file("${local.permissions_dir}/${local.manifest.data_plane_apis_file}")),
    local.is_org_scope ? jsondecode(file("${local.permissions_dir}/${local.manifest.organization_data_plane_apis_file}")) : [],
  )

  audit_logs                          = jsondecode(file("${local.permissions_dir}/${local.manifest.audit_logs_file}"))
  audit_logs_topic                    = local.audit_logs.topic
  audit_logs_subscription             = local.audit_logs.subscription
  audit_logs_sink                     = local.audit_logs.sink
  audit_logs_ack_deadline_seconds     = local.audit_logs.ack_deadline_seconds
  audit_logs_admin_activity_clause    = local.audit_logs.admin_activity_clause
  audit_logs_policy_denied_clause     = local.audit_logs.policy_denied_clause
  audit_logs_data_access_clause       = local.audit_logs.data_access_clause
  audit_logs_token_data_access_clause = local.audit_logs.token_data_access_clause
  audit_logs_exclusion_clause         = local.audit_logs.exclusion_clause

  custom_role_metadata    = local.manifest.custom_role
  custom_role_id          = "${local.custom_role_metadata.role_id_prefix}_${local.connector_suffix}"
  custom_role_permissions = jsondecode(file("${local.permissions_dir}/${local.manifest.custom_role.permissions_file}"))
  has_custom_role         = length(local.custom_role_permissions) > 0
}
