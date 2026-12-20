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
