# Organization

Creates Act's scanner service account in a host project and grants it the organization roles. Set the variables to the onboarding values Act issues for the organization, apply, then register the service account with Act.

The identity that applies needs permission to create service accounts and enable APIs on the host project, and to grant roles on the organization. Configure the `google` provider yourself; the module has no provider block.
