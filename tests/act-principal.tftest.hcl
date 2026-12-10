mock_provider "google" {}

variables {
  project_id         = "act-project"
  act_principal      = "principal://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-connectors/subject/6f1c2d3e-4b5a-4978-8695-a4b3c2d1e0f9"
  service_account_id = "act-0f1e2d3c4b5a"
  connector_id       = "0f1e2d3c-4b5a-6978-8695-a4b3c2d1e0f9"
}

run "shared_pool_principal_with_matching_external_id_plans" {
  command = plan

  variables {
    external_id = "6F1C2D3E-4B5A-4978-8695-A4B3C2D1E0F9"
  }

  assert {
    condition     = google_service_account_iam_member.workload_identity_user.member == var.act_principal
    error_message = "The shared-pool principal is bound as given."
  }
}

run "shared_pool_principal_without_external_id_plans" {
  command = plan

  assert {
    condition     = google_service_account_iam_member.workload_identity_user.role == "roles/iam.workloadIdentityUser"
    error_message = "An empty external_id skips the subject match."
  }
}

run "shared_pool_principal_with_mismatched_external_id_fails" {
  command = plan

  variables {
    external_id = "11111111-2222-4333-8444-555555555555"
  }

  expect_failures = [google_service_account_iam_member.workload_identity_user]
}

run "per_connector_principal_with_other_pool_fails" {
  command = plan

  variables {
    act_principal = "principalSet://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-aaaaaaaaaaaa/attribute.aws_role/act-gcp-scanner"
  }

  expect_failures = [google_service_account_iam_member.workload_identity_user]
}

run "malformed_principal_fails_validation" {
  command = plan

  variables {
    act_principal = "serviceAccount:someone@example.com"
  }

  expect_failures = [var.act_principal]
}

run "shared_pool_principal_with_non_uuid_subject_fails_validation" {
  command = plan

  variables {
    act_principal = "principal://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-connectors/subject/not-a-uuid"
  }

  expect_failures = [var.act_principal]
}

run "principal_in_another_shared_pool_fails_validation" {
  command = plan

  variables {
    act_principal = "principal://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/other-pool/subject/6f1c2d3e-4b5a-4978-8695-a4b3c2d1e0f9"
  }

  expect_failures = [var.act_principal]
}
