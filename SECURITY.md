# Security policy

## Reporting a vulnerability

Report vulnerabilities privately, never in public issues, discussions or pull requests:

- GitHub private vulnerability reporting: https://github.com/act-security/terraform-gcp-act/security/advisories/new (preferred)
- Email: security@act.security

Include the module version, the Terraform and provider versions, a configuration with every secret removed, and the impact you see.

## What to expect

- Acknowledgement within 3 business days.
- Triage within 10 business days.
- Coordinated disclosure: 90 days, or the fixed release if that comes first. We credit reporters unless they ask us not to.

## Supported versions

Before 1.0, only the latest release gets fixes. From 1.0, the latest minor of the current major.

## Scope

In scope: this module, the Google Cloud roles, IAM bindings, log sink, Pub/Sub resources and APIs it creates, and the GitHub workflows. A release that grants a role to anything other than the scanner service account or `act_principal`, grants a role at a node above the connected project or organization, or grants a role or permission that `permissions/` does not list, is a vulnerability.

Out of scope: the Act platform itself (report it to security@act.security directly).

## What the module grants

Every permission ships inside the release, in `permissions/`, and the README lists them. The inputs are only the scope, Act's principal and the onboarding values, never role content. The module never creates a service account key, a workload identity pool or a change to the organization's audit configuration. Compare `permissions_hash` across versions to see whether an upgrade changes what Act can read.
