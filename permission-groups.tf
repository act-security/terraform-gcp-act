locals {
  group_grants = { for entry in local.manifest.permission_groups : entry.group => {
    roles = { for grant in try(entry.roles, []) : grant.scope => grant.role }
    apis  = try(entry.apis, [])
  } }
  admin_activity_roles = local.group_grants.admin_activity_logs.roles
  admin_activity_api   = one(local.group_grants.admin_activity_logs.apis)
  data_access_roles    = local.group_grants.data_access_logs.roles

  admin_activity_logs  = var.permission_groups == null ? null : try(var.permission_groups.admin_activity_logs, null)
  logs_project_setting = try(local.admin_activity_logs.logs_project, null)
  logs_region_setting  = try(local.admin_activity_logs.logs_region, null)

  data_access_logs       = var.permission_groups != null && can(var.permission_groups.data_access_logs)
  audit_logs_sink_filter = "(${local.audit_logs_admin_activity_clause} OR ${local.audit_logs_policy_denied_clause} OR ${local.data_access_logs ? local.audit_logs_data_access_clause : local.audit_logs_token_data_access_clause}) AND ${local.audit_logs_exclusion_clause}"

  audit_logs_name_suffix = var.audit_logs_legacy_names ? "" : "-${local.connector_suffix}"

  audit_logs_enabled       = local.admin_activity_logs != null
  audit_logs_project_input = local.logs_project_setting == null ? "" : local.logs_project_setting
  audit_logs_project_id    = local.audit_logs_project_input != "" ? local.audit_logs_project_input : var.project_id
  audit_logs_region        = local.logs_region_setting == null ? "" : local.logs_region_setting
}
