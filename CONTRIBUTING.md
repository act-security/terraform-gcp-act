# Contributing

## Setup

```sh
mise trust && mise install
make check
```

`mise.toml` pins every tool and `mise.lock` pins their checksums for Linux, macOS and Windows. CI installs from the same files, so a green `make check` locally means a green CI run. After changing a tool version, run `mise lock --platform linux-x64,linux-arm64,macos-arm64,macos-x64,windows-x64`.

## Checks

| Command | What it runs |
|---|---|
| `make fmt-check` | `terraform fmt -recursive -check` |
| `make lint` | tflint with every rule of the Terraform ruleset, on the module and every example, and a typecheck of `scripts/` |
| `make docs-check` | fails when `docs/permissions.md` differs from `permissions/` or the README differs from what terraform-docs generates; `make docs` regenerates them |
| `make validate` | `terraform validate` on the module and every example |
| `make test` | `terraform test` with mock `google` provider, no GCP project needed |
| `make workflow-lint` | actionlint and zizmor |

CI runs `validate` on Terraform 1.5.7 and the pinned version, and `test` on Terraform 1.7.5 and the pinned version, because mock providers need 1.7. `scripts/render-permissions.ts` runs on Node from `mise.toml`; `make lint` also typechecks it.

## Applying against a real project

Point the `google` provider at a sandbox project or organization, apply one of the `examples/` with the onboarding values of a test connector, register the service account with Act to check that Act accepts it, then destroy.

## Permissions

`permissions/` is the only place permissions live: `manifest.json` names the custom role, the deployment version and the permission groups, each with the `roles` (`role` and `scope`: `subscription`, `logs_project` or `organization`) and `apis` it grants, and the other files list the roles per scope, the APIs, the custom role permissions and the audit-log names and filter clauses. The roles, APIs, custom role, audit-log resources and the Permissions section of the README are all built from these files. The content mirrors what Act requests from the console; change it only together with Act's onboarding. Granting more is a breaking change: title the pull request `feat!:` so release-please cuts a major version.

`deployment_version` in `manifest.json` is the value Act ships with this content; the scanner service account's description carries it. Update it together with the permission content, to the version Act ships with that content.

## Rules

- No comments in Terraform, TypeScript, YAML or the Makefile. Put the reasoning in variable descriptions, the README headers (`.header.md`) or the pull request.
- The module uses only the `google` provider and has no `provider` block. Examples configure it.
- Resource addresses are a contract: a deployment's state under `module.act` must plan with no changes after the source switches. Never rename a resource or change its `count` or `for_each` keys; `tests/addresses.tftest.hcl` pins them.
- Pull request titles are conventional commits. Pull requests are squash-merged, and release-please builds versions and the changelog from the titles.
- Never commit a real key, token, project ID, organization ID or service account. Use the placeholders already in the examples and tests.

## Pull requests from forks

CI does not run on pull requests from forks. A maintainer reviews the diff, pushes the commits to a branch in this repository and opens a new pull request from it. The contributor keeps authorship of the commits.

## Releases

Maintainers merge the release pull request release-please opens. Merging it tags `vX.Y.Z`, and the Terraform Registry publishes the tag. The release pull request also moves the exact `version` in the README examples, between the `x-release-please` markers in `.header.md`, to the new release.

See also [SECURITY.md](SECURITY.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
