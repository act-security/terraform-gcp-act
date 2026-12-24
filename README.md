# Act module for GCP

Creates the Google Cloud resources [Act](https://act.security) needs to read a project or an organization: a service account that Act's workload identity principal impersonates, the predefined roles and APIs it needs, and optionally the organization log sink, Pub/Sub topic and subscription that stream Cloud Audit Logs to Act. The module uses only the `google` provider and creates nothing in Act; registering the service account with Act is covered in Act's documentation.

Its inputs are the onboarding values Act issues for the connector (`act_principal`, `service_account_id`, `connector_id`, the project and, for an organization, `organization_id`). Its outputs are what you register with Act afterwards. Set `organization_id` to connect an organization; leave it null to connect the project in `project_id`.

## Usage

<!-- x-release-please-start-version -->
```hcl
provider "google" {
  project = "act-host-project"
}

module "act" {
  source  = "act-security/act/gcp"
  version = "1.1.0"

  project_id         = "act-host-project"
  organization_id    = "123456789012"
  act_principal      = "principalSet://iam.googleapis.com/projects/123456789/locations/global/workloadIdentityPools/act-0f1e2d3c4b5a/attribute.aws_role/act-gcp-scanner"
  service_account_id = "act-0f1e2d3c4b5a"
  connector_id       = "0f1e2d3c-4b5a-4978-8695-a4b3c2d1e0f9"

  permission_groups = {
    access_map          = {}
    admin_activity_logs = { logs_region = "europe-west1" }
  }
}
```
<!-- x-release-please-end -->

Pass `permission_groups` as Act's onboarding lists them. `admin_activity_logs` needs `organization_id`; `data_access_logs` needs `admin_activity_logs`. See [`examples/`](examples) for a project, an organization and an organization with audit logs.

A deployment created by Act's downloaded module keeps its Terraform state under `module.act`. The resource addresses here are the same, so once the inputs are renamed as described under "Upgrading" below, pointing `source` at this module plans with no changes.

## Upgrading from Act's previous GCP Terraform

Swapping `source` is not enough: some inputs were renamed or replaced. Terraform rejects the old names with `Unsupported argument`, and deleting the audit-log inputs without the replacement makes the plan destroy the organization sink, topic and subscription.

| Previous input | This module |
|---|---|
| `org_id` | `organization_id` |
| `enable_audit_logs = true`, `audit_logs_project_id`, `audit_logs_region` | `permission_groups = { access_map = {}, admin_activity_logs = { logs_project = "...", logs_region = "..." } }` |
| `audit_logs_legacy_names` | `audit_logs_legacy_names`, unchanged: keep `true` when the unsuffixed names (`act-audit-logs`, `act-audit-logs-sub`, `act-audit-logs-sink`) already exist |

`permission_groups` is the one input for audit logs here: `logs_project` and `logs_region` replace `audit_logs_project_id` and `audit_logs_region`, and both are optional. The other inputs keep their names. Run `terraform plan` and confirm it shows no destroys before you apply.

## Compatibility

Terraform 1.5.7 or later and the Google provider 6.0 or later. The module has no provider block: configure `google` in the caller. The tests in `tests/` use a mock provider and need Terraform 1.7 or later.

## Permissions

Act's service account gets these roles at the project or the organization and nothing else: exactly what Act requests when you connect Google Cloud from the Act console. The files in [`permissions/`](permissions) are the only source; the module and this section are built from them, and CI fails when this section drifts from them. The service account's description carries `deployment 20261220-57f817b5`.

### Project roles

Without `organization_id`, granted on `project_id`, listed in [`permissions/project-roles.json`](permissions/project-roles.json):

| Role | Why |
| ---- | --- |
| [`roles/viewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads the resources the scanner inventories. |
| [`roles/iam.securityReviewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads IAM policies and security configuration. |
| [`roles/cloudasset.viewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads resource collections through Cloud Asset Inventory. |
| [`roles/serviceusage.serviceUsageViewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads which APIs are enabled. |
| [`roles/logging.privateLogViewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads private audit logs. |
| [`roles/resourcemanager.tagViewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads resource tags. |
| [`roles/container.viewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads GKE clusters. |
| [`roles/recommender.viewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads IAM recommendations. |
| [`roles/iam.workloadIdentityPoolViewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads workload identity pools. |
| [`roles/policyanalyzer.activityAnalysisViewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads service account activity analysis. |
| [`roles/cloudaicompanion.codeRepositoryIndexesViewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads Gemini Code Assist code repository indexes and repository groups. |

### Organization roles

With `organization_id`, granted on the organization, listed in [`permissions/organization-roles.json`](permissions/organization-roles.json):

| Role | Why |
| ---- | --- |
| [`roles/viewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads the resources the scanner inventories. |
| [`roles/browser`](https://cloud.google.com/iam/docs/understanding-roles) | Reads the organization and folder nodes, so every scanned project's ancestor chain resolves. |
| [`roles/cloudasset.viewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads resource collections and resolves which projects the connection covers, including those nested in folders. |
| [`roles/iam.securityReviewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads IAM policies and security configuration. |
| [`roles/serviceusage.serviceUsageViewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads which APIs are enabled. |
| [`roles/policyanalyzer.activityAnalysisViewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads service account activity analysis. |
| [`roles/cloudaicompanion.codeRepositoryIndexesViewer`](https://cloud.google.com/iam/docs/understanding-roles) | Reads Gemini Code Assist code repository indexes and repository groups. |

### Custom role

`actSecurityCustom_<connector>` (Act Security Custom Role, stage GA) is created only when [`permissions/custom-role-permissions.json`](permissions/custom-role-permissions.json) lists permissions. It lists none today, so no custom role exists.

### APIs

Enabled on `project_id` and never disabled on destroy. Bootstrap APIs, from [`permissions/bootstrap-apis.json`](permissions/bootstrap-apis.json): `iam.googleapis.com`, `iamcredentials.googleapis.com`, `cloudresourcemanager.googleapis.com`, `serviceusage.googleapis.com`. Data-plane APIs, from [`permissions/data-plane-apis.json`](permissions/data-plane-apis.json): `cloudasset.googleapis.com`, `accesscontextmanager.googleapis.com`, `cloudidentity.googleapis.com`, `compute.googleapis.com`, `container.googleapis.com`, `dns.googleapis.com`, `storage.googleapis.com`, `bigquery.googleapis.com`, `logging.googleapis.com`, `sqladmin.googleapis.com`, `alloydb.googleapis.com`, `spanner.googleapis.com`, `redis.googleapis.com`, `pubsub.googleapis.com`, `secretmanager.googleapis.com`, `cloudkms.googleapis.com`, `artifactregistry.googleapis.com`, `cloudfunctions.googleapis.com`, `run.googleapis.com`, `vpcaccess.googleapis.com`, `recommender.googleapis.com`, `policyanalyzer.googleapis.com`, `orgpolicy.googleapis.com`. With `organization_id`, also from [`permissions/organization-data-plane-apis.json`](permissions/organization-data-plane-apis.json): `admin.googleapis.com`.

### Permission groups

Set `permission_groups` to the groups Act's onboarding lists. `access_map` is always on. An unknown group fails at plan.

| Group | What it grants | Roles | APIs | Settings |
| ----- | -------------- | ----- | ---- | -------- |
| `access_map` | **Access map.** Always on. The predefined roles and APIs below, at the project or the organization. | none | none | none |
| `admin_activity_logs` | **Admin Activity logs.** Organization scope only. Streams Admin Activity and Policy Denied audit logs, and the IAM and STS token Data Access entries the organization logs, through an organization log sink into a Pub/Sub topic and pull subscription, and grants Act the roles below. | `roles/pubsub.subscriber` on the subscription, `roles/monitoring.viewer` on the logs project, `roles/logging.viewer` on the organization | `monitoring.googleapis.com` | `logs_project`, `logs_region` |
| `data_access_logs` | **Data Access logs.** Requires admin_activity_logs. Widens the sink to every Data Access audit log and grants Act the role below. It never changes the organization's audit configuration. | `roles/logging.privateLogViewer` on the organization | none | none |

### Audit-log streaming

With `admin_activity_logs`, from [`permissions/audit-logs.json`](permissions/audit-logs.json): topic `act-audit-logs`, subscription `act-audit-logs-sub` and organization sink `act-audit-logs-sink`, each suffixed with the first 12 characters of the connector ID unless `audit_logs_legacy_names` is true. The subscription's acknowledgement deadline is 300 seconds.

The sink filter is `(LOG_ID("cloudaudit.googleapis.com/activity") OR LOG_ID("cloudaudit.googleapis.com/policy") OR (LOG_ID("cloudaudit.googleapis.com/data_access") AND protoPayload.serviceName=("iamcredentials.googleapis.com" OR "sts.googleapis.com"))) AND NOT protoPayload.serviceName="k8s.io"`. With `data_access_logs` it routes every Data Access entry: `(LOG_ID("cloudaudit.googleapis.com/activity") OR LOG_ID("cloudaudit.googleapis.com/policy") OR LOG_ID("cloudaudit.googleapis.com/data_access")) AND NOT protoPayload.serviceName="k8s.io"`.

## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.5.7 |
| google | >= 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| google | >= 6.0 |



## Resources

| Name | Type |
| ---- | ---- |
| [google_logging_organization_sink.audit_logs](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/logging_organization_sink) | resource |
| [google_organization_iam_custom_role.act_security_custom](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_custom_role) | resource |
| [google_organization_iam_member.act_security_custom_binding](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_organization_iam_member.audit_logs_logging_viewer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_organization_iam_member.audit_logs_private_log_viewer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_organization_iam_member.org_scope_roles](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_project_iam_custom_role.act_security_custom](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_custom_role) | resource |
| [google_project_iam_member.act_security_custom_binding](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.audit_logs_monitoring_viewer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.project_scope_roles](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_service.monitoring](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_service) | resource |
| [google_project_service.required_apis](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_service) | resource |
| [google_pubsub_subscription.audit_logs](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/pubsub_subscription) | resource |
| [google_pubsub_subscription_iam_member.audit_logs_act_subscriber](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/pubsub_subscription_iam_member) | resource |
| [google_pubsub_topic.audit_logs](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/pubsub_topic) | resource |
| [google_pubsub_topic_iam_member.audit_logs_sink_writer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/pubsub_topic_iam_member) | resource |
| [google_service_account.act_scanner](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account) | resource |
| [google_service_account_iam_member.workload_identity_user](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account_iam_member) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| act\_principal | Act Security workload identity principal authorized to impersonate the scanner service account, from Act's onboarding values: either a principalSet on a per-connector pool (.../workloadIdentityPools/act-<12 hex of connector\_id>/attribute.aws\_role/<role>) or a principal in the shared pool (.../workloadIdentityPools/act-connectors/subject/<external\_id>). | `string` | n/a | yes |
| connector\_id | Act Security connector UUID, from Act's onboarding values. | `string` | n/a | yes |
| project\_id | GCP project ID. Without organization\_id: the project to scan. With organization\_id: the host project that owns the scanner service account and, unless admin\_activity\_logs sets logs\_project, the audit-log topic and subscription. | `string` | n/a | yes |
| service\_account\_id | Account ID of the scanner service account this deployment creates, from Act's onboarding values. | `string` | n/a | yes |
| audit\_logs\_legacy\_names | Keep the shared, unsuffixed names (act-audit-logs, act-audit-logs-sub, act-audit-logs-sink) for the audit-log topic, subscription and sink. Set true on a deployment that already created them, or apply replaces them. New deployments leave it false and get names suffixed with the connector, so connectors in one organization never share a sink. | `bool` | `false` | no |
| external\_id | Act Security external ID of the connector, the subject of a shared-pool act\_principal, from Act's onboarding values. When set with a principal:// act\_principal it must match its subject. | `string` | `null` | no |
| organization\_id | GCP organization ID, for example `123456789012`. Null connects the project in project\_id; set it to connect the whole organization. | `string` | `null` | no |
| permission\_groups | Permission groups this connector has, keyed by the group's script name in snake\_case: access\_map = {} (always on), admin\_activity\_logs = { logs\_project, logs\_region } (needs organization\_id). data\_access\_logs = {} (needs admin\_activity\_logs): widens the sink to every Data Access entry and grants roles/logging.privateLogViewer on the organization. It never changes the organization's audit configuration; turn Data Access logs on there with google\_organization\_iam\_audit\_config. Null is access\_map alone. A group set to null is an error: leave it out to turn it off. A setting set to null takes its default. Removing a key removes the group on apply. | `any` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| audit\_logs\_region | Region the audit-log topic's message storage is pinned to; null when unpinned or when permission\_groups has no admin\_activity\_logs. Registration on Act's side takes it alongside the subscription. |
| audit\_logs\_subscription | Pub/Sub subscription Act pulls Cloud Audit Logs from. Provide this to Act Security when permission\_groups has admin\_activity\_logs; null otherwise. |
| deployment\_version | The Act deployment version this release grants, stamped on the scanner service account's description. |
| permissions\_hash | SHA-256 over the permission files of this release. Compare it across versions to see whether an upgrade changes what Act can read. |
| service\_account\_email | Email of the created service account. Provide this to Act Security to complete the connection setup. |