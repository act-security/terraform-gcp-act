mock_provider "google" {}

variables {
  project_id         = "act-host-project"
  organization_id    = "123456789012"
  act_principal      = "principalSet://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-0f1e2d3c4b5a/attribute.aws_role/act-gcp-scanner"
  service_account_id = "act-0f1e2d3c4b5a"
  connector_id       = "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f9"
}

run "unset_has_no_audit_logs" {
  command = plan

  assert {
    condition     = length(google_logging_organization_sink.audit_logs) == 0 && output.audit_logs_subscription == null
    error_message = "Permission_groups = null is access_map alone and must not add audit logs."
  }
}

run "access_map_only" {
  command = plan

  variables {
    permission_groups = { access_map = {} }
  }

  assert {
    condition     = length(google_logging_organization_sink.audit_logs) == 0 && length(google_organization_iam_member.org_scope_roles) > 0
    error_message = "Access_map alone must grant the organization roles and no audit logs."
  }
}

run "admin_activity_logs_defaults" {
  command = plan

  variables {
    permission_groups = { access_map = {}, admin_activity_logs = {} }
  }

  assert {
    condition     = google_logging_organization_sink.audit_logs[0].filter == "(LOG_ID(\"cloudaudit.googleapis.com/activity\") OR LOG_ID(\"cloudaudit.googleapis.com/policy\") OR (LOG_ID(\"cloudaudit.googleapis.com/data_access\") AND protoPayload.serviceName=(\"iamcredentials.googleapis.com\" OR \"sts.googleapis.com\"))) AND NOT protoPayload.serviceName=\"k8s.io\""
    error_message = "Without the data_access_logs group the sink must route Admin Activity, Policy Denied and IAM and STS token Data Access entries."
  }
  assert {
    condition     = google_logging_organization_sink.audit_logs[0].name == "act-audit-logs-sink-0f1e2d3c4b5a" && google_pubsub_topic.audit_logs[0].name == "act-audit-logs-0f1e2d3c4b5a"
    error_message = "A new deployment must name the sink and topic after the connector."
  }
  assert {
    condition     = output.audit_logs_subscription == "projects/act-host-project/subscriptions/act-audit-logs-sub-0f1e2d3c4b5a"
    error_message = "Admin_activity_logs must default the logs project to the host project."
  }
  assert {
    condition     = output.audit_logs_region == null
    error_message = "Admin_activity_logs must default to no region."
  }
}

run "admin_activity_logs_settings" {
  command = plan

  variables {
    permission_groups = {
      admin_activity_logs = { logs_project = "act-logs-project", logs_region = "europe-west1" }
    }
  }

  assert {
    condition     = output.audit_logs_subscription == "projects/act-logs-project/subscriptions/act-audit-logs-sub-0f1e2d3c4b5a"
    error_message = "Logs_project must place the subscription."
  }
  assert {
    condition     = output.audit_logs_region == "europe-west1"
    error_message = "Logs_region must pin the topic."
  }
}

run "null_settings_take_defaults" {
  command = plan

  variables {
    permission_groups = { admin_activity_logs = { logs_project = null, logs_region = null } }
  }

  assert {
    condition     = output.audit_logs_subscription == "projects/act-host-project/subscriptions/act-audit-logs-sub-0f1e2d3c4b5a" && output.audit_logs_region == null
    error_message = "Null settings must take their defaults."
  }
}

run "data_access_logs_widens_the_sink_and_grants_the_log_viewer" {
  command = plan

  variables {
    permission_groups = { access_map = {}, admin_activity_logs = {}, data_access_logs = {} }
  }

  assert {
    condition     = google_logging_organization_sink.audit_logs[0].filter == "(LOG_ID(\"cloudaudit.googleapis.com/activity\") OR LOG_ID(\"cloudaudit.googleapis.com/policy\") OR LOG_ID(\"cloudaudit.googleapis.com/data_access\")) AND NOT protoPayload.serviceName=\"k8s.io\""
    error_message = "With the data_access_logs group the sink must route Admin Activity, Policy Denied and Data Access."
  }
  assert {
    condition     = length(google_organization_iam_member.audit_logs_private_log_viewer) == 1 && google_organization_iam_member.audit_logs_private_log_viewer[0].role == "roles/logging.privateLogViewer"
    error_message = "Data_access_logs must grant roles/logging.privateLogViewer on the organization."
  }
}

run "without_data_access_logs_no_log_viewer_grant" {
  command = plan

  variables {
    permission_groups = { access_map = {}, admin_activity_logs = {} }
  }

  assert {
    condition     = length(google_organization_iam_member.audit_logs_private_log_viewer) == 0
    error_message = "Without data_access_logs the privateLogViewer grant must be absent."
  }
}

run "data_access_logs_without_admin_activity_logs_fails" {
  command = plan

  variables {
    permission_groups = { access_map = {}, data_access_logs = {} }
  }

  expect_failures = [var.permission_groups]
}

run "data_access_logs_setting_fails" {
  command = plan

  variables {
    permission_groups = { admin_activity_logs = {}, data_access_logs = { services = "all" } }
  }

  expect_failures = [var.permission_groups]
}

run "unknown_group_fails" {
  command = plan

  variables {
    permission_groups = { kubernetes = {} }
  }

  expect_failures = [var.permission_groups]
}

run "access_map_setting_fails" {
  command = plan

  variables {
    permission_groups = { access_map = { logs_project = "act-logs-project" } }
  }

  expect_failures = [var.permission_groups]
}

run "unknown_admin_activity_logs_setting_fails" {
  command = plan

  variables {
    permission_groups = { admin_activity_logs = { logs_retention = "7d" } }
  }

  expect_failures = [var.permission_groups]
}

run "null_group_fails" {
  command = plan

  variables {
    permission_groups = { admin_activity_logs = null }
  }

  expect_failures = [var.permission_groups]
}

run "non_object_group_fails" {
  command = plan

  variables {
    permission_groups = { admin_activity_logs = true }
  }

  expect_failures = [var.permission_groups]
}

run "non_object_permission_groups_fails" {
  command = plan

  variables {
    permission_groups = ["admin_activity_logs"]
  }

  expect_failures = [var.permission_groups]
}

run "invalid_logs_region_fails" {
  command = plan

  variables {
    permission_groups = { admin_activity_logs = { logs_region = "europe" } }
  }

  expect_failures = [var.permission_groups]
}

run "data_access_history_fails" {
  command = plan

  variables {
    permission_groups = { admin_activity_logs = {}, data_access_history = {} }
  }

  expect_failures = [var.permission_groups]
}

run "old_history_setting_fails" {
  command = plan

  variables {
    permission_groups = { admin_activity_logs = { logs_data_access_history = true } }
  }

  expect_failures = [var.permission_groups]
}

run "legacy_names_are_kept_on_request" {
  command = plan

  variables {
    permission_groups       = { access_map = {}, admin_activity_logs = {} }
    audit_logs_legacy_names = true
  }

  assert {
    condition     = google_logging_organization_sink.audit_logs[0].name == "act-audit-logs-sink" && output.audit_logs_subscription == "projects/act-host-project/subscriptions/act-audit-logs-sub"
    error_message = "Audit_logs_legacy_names must keep the shared names."
  }
}

run "legacy_names_keep_the_existing_resource_names" {
  command = plan

  variables {
    permission_groups       = { access_map = {}, admin_activity_logs = {} }
    audit_logs_legacy_names = true
  }

  assert {
    condition     = google_pubsub_topic.audit_logs[0].name == "act-audit-logs" && google_pubsub_subscription.audit_logs[0].name == "act-audit-logs-sub" && google_logging_organization_sink.audit_logs[0].name == "act-audit-logs-sink"
    error_message = "Legacy names must keep the names an existing deployment holds, so nothing is replaced."
  }
}

run "admin_activity_logs_without_organization_fails" {
  command = plan

  variables {
    organization_id   = null
    permission_groups = { access_map = {}, admin_activity_logs = {} }
  }

  expect_failures = [google_service_account.act_scanner]
}

run "invalid_organization_id_fails" {
  command = plan

  variables {
    organization_id = "organizations/123456789012"
  }

  expect_failures = [var.organization_id]
}
