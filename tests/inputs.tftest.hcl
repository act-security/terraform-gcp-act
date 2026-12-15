mock_provider "google" {}

variables {
  project_id         = "act-project"
  act_principal      = "principalSet://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-0f1e2d3c4b5a/attribute.aws_role/act-gcp-scanner"
  service_account_id = "act-0f1e2d3c4b5a"
  connector_id       = "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f9"
}

run "non_uuid_connector_id_fails_validation" {
  command = plan

  variables {
    connector_id = "not-a-uuid"
  }

  expect_failures = [var.connector_id]
}

run "uuid_v1_connector_id_fails_validation" {
  command = plan

  variables {
    connector_id = "0f1e2d3c-4b5a-1978-8695-a4b3c2d1e0f9"
  }

  expect_failures = [var.connector_id]
}

run "short_service_account_id_fails_validation" {
  command = plan

  variables {
    service_account_id = "act-1"
  }

  expect_failures = [var.service_account_id]
}

run "uppercase_service_account_id_fails_validation" {
  command = plan

  variables {
    service_account_id = "Act-0f1e2d3c4b5a"
  }

  expect_failures = [var.service_account_id]
}

run "overlong_service_account_id_fails_validation" {
  command = plan

  variables {
    service_account_id = "act-0f1e2d3c4b5a0f1e2d3c4b5a0f1e2d3c"
  }

  expect_failures = [var.service_account_id]
}
