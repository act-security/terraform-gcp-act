variable "project_id" {
  description = "GCP project ID. Without organization_id: the project to scan. With organization_id: the host project that owns the scanner service account and, unless admin_activity_logs sets logs_project, the audit-log topic and subscription."
  type        = string
}

variable "organization_id" {
  description = "GCP organization ID, for example `123456789012`. Null connects the project in project_id; set it to connect the whole organization."
  type        = string
  default     = null

  validation {
    condition     = var.organization_id == null || can(regex("^[0-9]+$", var.organization_id))
    error_message = "organization_id must be the numeric GCP organization ID, or null for project scope."
  }
}

variable "act_principal" {
  description = "Act Security workload identity principal authorized to impersonate the scanner service account, from Act's onboarding values: either a principalSet on a per-connector pool (.../workloadIdentityPools/act-<12 hex of connector_id>/attribute.aws_role/<role>) or a principal in the shared pool (.../workloadIdentityPools/act-connectors/subject/<external_id>)."
  type        = string

  validation {
    condition = (
      can(regex("^principalSet://iam\\.googleapis\\.com/projects/[0-9]+/locations/global/workloadIdentityPools/[a-z0-9-]+/attribute\\.aws_role/[A-Za-z0-9_+=,.@-]+$", var.act_principal)) ||
      can(regex("^principal://iam\\.googleapis\\.com/projects/[0-9]+/locations/global/workloadIdentityPools/act-connectors/subject/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.act_principal))
    )
    error_message = "act_principal must be the principal Act issued for this connector."
  }
}

variable "service_account_id" {
  description = "Account ID of the scanner service account this deployment creates, from Act's onboarding values."
  type        = string

  validation {
    condition     = can(regex("^[a-z](?:[-a-z0-9]{4,28}[a-z0-9])$", var.service_account_id))
    error_message = "service_account_id must be a GCP service account ID: 6 to 30 characters, lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "connector_id" {
  description = "Act Security connector UUID, from Act's onboarding values."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-4[0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$", var.connector_id))
    error_message = "connector_id must be a UUIDv4."
  }
}

variable "external_id" {
  description = "Act Security external ID of the connector, the subject of a shared-pool act_principal, from Act's onboarding values. When set with a principal:// act_principal it must match its subject."
  type        = string
  default     = null
}

variable "audit_logs_legacy_names" {
  description = "Keep the shared, unsuffixed names (act-audit-logs, act-audit-logs-sub, act-audit-logs-sink) for the audit-log topic, subscription and sink. Set true on a deployment that already created them, or apply replaces them. New deployments leave it false and get names suffixed with the connector, so connectors in one organization never share a sink."
  type        = bool
  default     = false
  nullable    = false
}

variable "permission_groups" {
  description = "Permission groups this connector has, keyed by the group's script name in snake_case: access_map = {} (always on), admin_activity_logs = { logs_project, logs_region } (needs organization_id). data_access_logs = {} (needs admin_activity_logs): widens the sink to every Data Access entry and grants roles/logging.privateLogViewer on the organization. It never changes the organization's audit configuration; turn Data Access logs on there with google_organization_iam_audit_config. Null is access_map alone. A group set to null is an error: leave it out to turn it off. A setting set to null takes its default. Removing a key removes the group on apply."
  type        = any
  default     = null

  validation {
    condition     = var.permission_groups == null || can(keys(var.permission_groups))
    error_message = "permission_groups must be an object keyed by permission group, such as { admin_activity_logs = {} }."
  }

  validation {
    condition     = var.permission_groups == null || try(alltrue([for group in values(var.permission_groups) : can(keys(group))]), false)
    error_message = "Each permission group must be an object of its settings, such as admin_activity_logs = {}. Leave a group out to turn it off."
  }

  validation {
    condition     = var.permission_groups == null || !can(var.permission_groups.data_access_logs) || can(var.permission_groups.admin_activity_logs)
    error_message = "permission_groups.data_access_logs requires admin_activity_logs: Data Access entries reach Act only through its sink."
  }

  validation {
    condition     = try(length(keys(var.permission_groups.data_access_logs)) == 0, true)
    error_message = "permission_groups.data_access_logs takes no settings. Upgrade the module."
  }

  validation {
    condition     = var.permission_groups == null || try(length(setsubtract(keys(var.permission_groups), ["access_map", "admin_activity_logs", "data_access_logs"])) == 0, false)
    error_message = "permission_groups has a group this module doesn't know. Known groups: access_map, admin_activity_logs, data_access_logs. Upgrade the module."
  }

  validation {
    condition     = try(length(keys(var.permission_groups.access_map)) == 0, true)
    error_message = "permission_groups.access_map takes no settings. Upgrade the module."
  }

  validation {
    condition     = try(length(setsubtract(keys(var.permission_groups.admin_activity_logs), ["logs_project", "logs_region"])) == 0, true)
    error_message = "permission_groups.admin_activity_logs takes only logs_project and logs_region. Upgrade the module."
  }

  validation {
    condition     = try(var.permission_groups.admin_activity_logs.logs_project, null) == null || can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.permission_groups.admin_activity_logs.logs_project))
    error_message = "permission_groups.admin_activity_logs.logs_project must be a GCP project ID."
  }

  validation {
    condition     = try(var.permission_groups.admin_activity_logs.logs_region, null) == null || can(regex("^[a-z]+-[a-z]+[0-9]+$", var.permission_groups.admin_activity_logs.logs_region))
    error_message = "permission_groups.admin_activity_logs.logs_region must be a GCP region such as us-east1 or europe-west1."
  }
}
