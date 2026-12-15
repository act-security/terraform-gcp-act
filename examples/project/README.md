# Project

Creates Act's scanner service account in one project, grants it the project roles and lets Act's workload identity principal impersonate it. Set the variables to the onboarding values Act issues for the project, apply, then register the service account with Act.

The identity that applies needs permission to create service accounts, grant project roles and enable APIs on the project. Configure the `google` provider yourself; the module has no provider block.
