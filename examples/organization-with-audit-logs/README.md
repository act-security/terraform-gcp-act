# Organization with audit logs

The organization example plus Cloud Audit Logs streaming: an organization log sink into a Pub/Sub topic and pull subscription in `logs_project`, and the grants Act needs to pull. Set `data_access_logs` to also route Data Access entries; turn those logs on in the organization's audit configuration yourself, the module never changes it.

Register the `audit_logs_subscription` and `audit_logs_region` outputs with Act. The identity that applies also needs permission to create log sinks on the organization and to manage Pub/Sub in `logs_project`.
