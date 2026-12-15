mock_provider "google" {}

variables {
  project_id         = "act-host-project"
  act_principal      = "principalSet://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-0f1e2d3c4b5a/attribute.aws_role/act-gcp-scanner"
  service_account_id = "act-0f1e2d3c4b5a"
  connector_id       = "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f9"
}

run "project_custom_role_id_is_valid" {
  command = plan

  module {
    source = "./tests/custom-role"
  }

  assert {
    condition     = can(regex("^[a-zA-Z0-9_.]+$", output.project_role_id)) && output.project_role_id == "actSecurityCustom_0f1e2d3c4b5a"
    error_message = "The custom role ID must hold only letters, digits, underscores and dots: the hyphens of the connector ID are stripped."
  }
}

run "organization_custom_role_id_is_valid" {
  command = plan

  module {
    source = "./tests/custom-role"
  }

  variables {
    organization_id = "123456789012"
  }

  assert {
    condition     = can(regex("^[a-zA-Z0-9_.]+$", output.organization_role_id)) && output.organization_role_id == "actSecurityCustom_0f1e2d3c4b5a"
    error_message = "The organization custom role ID must hold only letters, digits, underscores and dots."
  }
}
