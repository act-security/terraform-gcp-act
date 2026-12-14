mock_provider "google" {}

variables {
  project_id         = "act-project"
  act_principal      = "principalSet://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-0f1e2d3c4b5a/attribute.aws_role/act-gcp-scanner"
  service_account_id = "act-0f1e2d3c4b5a"
  connector_id       = "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f9"
}

run "access_map_only_outputs" {
  command = plan

  variables {
    permission_groups = { access_map = {} }
  }

  assert {
    condition     = output.audit_logs_subscription == null && output.audit_logs_region == null
    error_message = "Project scope has no audit-log outputs."
  }

  assert {
    condition     = length(google_project_iam_member.project_scope_roles) == 11
    error_message = "Project scope binds eleven project roles."
  }
}

run "admin_activity_logs_fails" {
  command = plan

  variables {
    permission_groups = { access_map = {}, admin_activity_logs = {} }
  }

  expect_failures = [google_service_account.act_scanner]
}

run "data_access_logs_fails" {
  command = plan

  variables {
    permission_groups = { access_map = {}, admin_activity_logs = {}, data_access_logs = {} }
  }

  expect_failures = [google_service_account.act_scanner]
}
