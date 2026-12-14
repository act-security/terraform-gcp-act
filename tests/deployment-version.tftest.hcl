mock_provider "google" {}

variables {
  project_id         = "act-project"
  act_principal      = "principalSet://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-0f1e2d3c4b5a/attribute.aws_role/act-gcp-scanner"
  service_account_id = "act-0f1e2d3c4b5a"
  connector_id       = "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f9"
}

run "service_account_carries_the_deployment_version" {
  command = plan

  assert {
    condition     = output.deployment_version == jsondecode(file("permissions/manifest.json")).deployment_version
    error_message = "The deployment_version output must be the version in permissions/manifest.json."
  }

  assert {
    condition     = strcontains(google_service_account.act_scanner.description, "(deployment ${output.deployment_version})")
    error_message = "The service account's description must carry the deployment version."
  }

  assert {
    condition     = can(regex("^[0-9a-f]{64}$", output.permissions_hash))
    error_message = "The permissions_hash output must be a SHA-256 hex digest."
  }
}
