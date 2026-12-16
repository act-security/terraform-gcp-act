mock_provider "google" {
  mock_resource "google_service_account" {
    defaults = {
      name  = "projects/act-host-project/serviceAccounts/act-0f1e2d3c4b5a@act-host-project.iam.gserviceaccount.com"
      email = "act-0f1e2d3c4b5a@act-host-project.iam.gserviceaccount.com"
    }
  }

  mock_resource "google_logging_organization_sink" {
    defaults = {
      writer_identity = "serviceAccount:o123456789012-1@gcp-sa-logging.iam.gserviceaccount.com"
    }
  }
}

variables {
  project_id         = "act-host-project"
  act_principal      = "principalSet://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-0f1e2d3c4b5a/attribute.aws_role/act-gcp-scanner"
  service_account_id = "act-0f1e2d3c4b5a"
  connector_id       = "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f9"
}

run "outputs_without_audit_logs" {
  command = apply

  assert {
    condition     = output.service_account_email == google_service_account.act_scanner.email
    error_message = "service_account_email is the scanner service account's email."
  }

  assert {
    condition     = output.audit_logs_subscription == null && output.audit_logs_region == null
    error_message = "The audit-log outputs are null without admin_activity_logs."
  }
}

run "outputs_with_audit_logs" {
  command = apply

  variables {
    organization_id   = "123456789012"
    permission_groups = { access_map = {}, admin_activity_logs = {} }
  }

  assert {
    condition     = output.audit_logs_subscription == "projects/${google_pubsub_subscription.audit_logs[0].project}/subscriptions/${google_pubsub_subscription.audit_logs[0].name}"
    error_message = "audit_logs_subscription is the full subscription path."
  }
}
