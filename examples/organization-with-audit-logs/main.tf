provider "google" {
  project = var.project_id
}

module "act" {
  source = "../.."

  project_id         = var.project_id
  organization_id    = var.organization_id
  act_principal      = var.act_principal
  service_account_id = var.service_account_id
  connector_id       = var.connector_id
  external_id        = var.external_id

  permission_groups = merge(
    {
      access_map          = {}
      admin_activity_logs = { logs_project = var.logs_project, logs_region = var.logs_region }
    },
    var.data_access_logs ? { data_access_logs = {} } : {},
  )
}
