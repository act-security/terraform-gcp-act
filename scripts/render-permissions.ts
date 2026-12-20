import { readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { parseArgs } from 'node:util'
import { match } from 'ts-pattern'
import { z } from 'zod'

const PERMISSIONS_DIR = 'permissions'
const MANIFEST_FILE = 'manifest.json'
const ALWAYS_ON_GROUP = 'access_map'
const PREDEFINED_ROLES_DOCS = 'https://cloud.google.com/iam/docs/understanding-roles'

const JsonFileSchema = z.string().endsWith('.json')
const RoleSchema = z.string().regex(/^roles\/[A-Za-z.]+$/)
const ApiSchema = z.string().regex(/^[a-z]+\.googleapis\.com$/)
const GRANT_SCOPE_LABELS = {
  subscription: 'the subscription',
  logs_project: 'the logs project',
  organization: 'the organization',
} as const
const GrantSchema = z.strictObject({ role: RoleSchema, scope: z.enum(['subscription', 'logs_project', 'organization']) })

const ManifestSchema = z.strictObject({
  deployment_version: z.string().regex(/^\d{8}-[0-9a-f]{8}$/),
  custom_role: z.strictObject({
    role_id_prefix: z.string().min(1),
    title: z.string().min(1),
    description: z.string().min(1),
    stage: z.string().min(1),
    permissions_file: JsonFileSchema,
  }),
  bootstrap_apis_file: JsonFileSchema,
  data_plane_apis_file: JsonFileSchema,
  organization_data_plane_apis_file: JsonFileSchema,
  project_roles_file: JsonFileSchema,
  organization_roles_file: JsonFileSchema,
  audit_logs_file: JsonFileSchema,
  permission_groups: z
    .array(
      z.strictObject({
        group: z.string().regex(/^[a-z_]+$/),
        label: z.string().min(1),
        description: z.string().min(1),
        settings: z.array(z.string().min(1)).optional(),
        roles: z.array(GrantSchema).optional(),
        apis: z.array(ApiSchema).optional(),
      }),
    )
    .min(1),
})

const RolesFileSchema = z.array(z.strictObject({ role: RoleSchema, reason: z.string().min(1) })).min(1)
const ApisFileSchema = z.array(ApiSchema).min(1)
const CustomRolePermissionsFileSchema = z.array(z.string().regex(/^[a-z]+\.[A-Za-z.]+$/))
const AuditLogsFileSchema = z.strictObject({
  topic: z.string().min(1),
  subscription: z.string().min(1),
  sink: z.string().min(1),
  ack_deadline_seconds: z.number().int().positive(),
  admin_activity_clause: z.string().min(1),
  policy_denied_clause: z.string().min(1),
  data_access_clause: z.string().min(1),
  token_data_access_clause: z.string().min(1),
  exclusion_clause: z.string().min(1),
})

const CliSchema = z.union([
  z.strictObject({ mode: z.literal('write'), target: z.string().min(1) }),
  z.strictObject({ mode: z.literal('check'), target: z.string().min(1) }),
])

type Manifest = z.infer<typeof ManifestSchema>
type Group = Manifest['permission_groups'][number]
type Role = z.infer<typeof RolesFileSchema>[number]
type AuditLogs = z.infer<typeof AuditLogsFileSchema>

main()

function main(): void {
  const cli = parseCliOrExit()
  const manifest = loadPermissionFile({ file: MANIFEST_FILE, schema: ManifestSchema })
  assertAlwaysOnGroup({ manifest })
  const markdown = renderPermissionsDoc({ manifest })
  match(cli)
    .with({ mode: 'write' }, ({ target }) => writeFileSync(target, markdown))
    .with({ mode: 'check' }, ({ target }) => failWhenStale({ target, markdown }))
    .exhaustive()
}

function parseCliOrExit(): z.infer<typeof CliSchema> {
  const { values } = parseArgs({ options: { write: { type: 'string' }, check: { type: 'string' } }, strict: true })
  const candidate = values.write === undefined ? { mode: 'check', target: values.check } : { mode: 'write', target: values.write }
  const parsed = CliSchema.safeParse(candidate)
  if (!parsed.success) {
    console.error('usage: render-permissions.ts --write <file> | --check <file>')
    process.exit(2)
  }
  return parsed.data
}

function loadPermissionFile<Schema extends z.ZodType>({ file, schema }: { file: string; schema: Schema }): z.infer<Schema> {
  const parsed = schema.safeParse(JSON.parse(readFileSync(join(PERMISSIONS_DIR, file), 'utf8')))
  if (!parsed.success) {
    throw new Error(`${PERMISSIONS_DIR}/${file} is invalid: ${z.prettifyError(parsed.error)}`)
  }
  return parsed.data
}

function assertAlwaysOnGroup({ manifest }: { manifest: Manifest }): void {
  if (!manifest.permission_groups.some(({ group }) => group === ALWAYS_ON_GROUP)) {
    throw new Error(`${PERMISSIONS_DIR}/${MANIFEST_FILE} has no ${ALWAYS_ON_GROUP} group`)
  }
}

function renderPermissionsDoc({ manifest }: { manifest: Manifest }): string {
  const projectRoles = loadPermissionFile({ file: manifest.project_roles_file, schema: RolesFileSchema })
  const organizationRoles = loadPermissionFile({ file: manifest.organization_roles_file, schema: RolesFileSchema })
  const bootstrapApis = loadPermissionFile({ file: manifest.bootstrap_apis_file, schema: ApisFileSchema })
  const dataPlaneApis = loadPermissionFile({ file: manifest.data_plane_apis_file, schema: ApisFileSchema })
  const organizationApis = loadPermissionFile({ file: manifest.organization_data_plane_apis_file, schema: ApisFileSchema })
  const customRolePermissions = loadPermissionFile({
    file: manifest.custom_role.permissions_file,
    schema: CustomRolePermissionsFileSchema,
  })
  const auditLogs = loadPermissionFile({ file: manifest.audit_logs_file, schema: AuditLogsFileSchema })
  return [
    '## Permissions',
    '',
    `Act's service account gets these roles at the project or the organization and nothing else: exactly what Act requests when you connect Google Cloud from the Act console. The files in [\`${PERMISSIONS_DIR}/\`](${PERMISSIONS_DIR}) are the only source; the module and this section are built from them, and CI fails when this section drifts from them. The service account's description carries \`deployment ${manifest.deployment_version}\`.`,
    '',
    '### Project roles',
    '',
    `Without \`organization_id\`, granted on \`project_id\`, listed in [\`${PERMISSIONS_DIR}/${manifest.project_roles_file}\`](${PERMISSIONS_DIR}/${manifest.project_roles_file}):`,
    '',
    ...renderRoleTable({ roles: projectRoles }),
    '',
    '### Organization roles',
    '',
    `With \`organization_id\`, granted on the organization, listed in [\`${PERMISSIONS_DIR}/${manifest.organization_roles_file}\`](${PERMISSIONS_DIR}/${manifest.organization_roles_file}):`,
    '',
    ...renderRoleTable({ roles: organizationRoles }),
    '',
    '### Custom role',
    '',
    `\`${manifest.custom_role.role_id_prefix}_<connector>\` (${manifest.custom_role.title}, stage ${manifest.custom_role.stage}) is created only when [\`${PERMISSIONS_DIR}/${manifest.custom_role.permissions_file}\`](${PERMISSIONS_DIR}/${manifest.custom_role.permissions_file}) lists permissions. ${renderCustomRolePermissions({ permissions: customRolePermissions })}`,
    '',
    '### APIs',
    '',
    `Enabled on \`project_id\` and never disabled on destroy. Bootstrap APIs, from [\`${PERMISSIONS_DIR}/${manifest.bootstrap_apis_file}\`](${PERMISSIONS_DIR}/${manifest.bootstrap_apis_file}): ${renderCodeList({ items: bootstrapApis })}. Data-plane APIs, from [\`${PERMISSIONS_DIR}/${manifest.data_plane_apis_file}\`](${PERMISSIONS_DIR}/${manifest.data_plane_apis_file}): ${renderCodeList({ items: dataPlaneApis })}. With \`organization_id\`, also from [\`${PERMISSIONS_DIR}/${manifest.organization_data_plane_apis_file}\`](${PERMISSIONS_DIR}/${manifest.organization_data_plane_apis_file}): ${renderCodeList({ items: organizationApis })}.`,
    '',
    '### Permission groups',
    '',
    `Set \`permission_groups\` to the groups Act's onboarding lists. \`${ALWAYS_ON_GROUP}\` is always on. An unknown group fails at plan.`,
    '',
    '| Group | What it grants | Roles | APIs | Settings |',
    '| ----- | -------------- | ----- | ---- | -------- |',
    ...manifest.permission_groups.map(
      (entry) =>
        `| \`${entry.group}\` | **${entry.label}.** ${entry.description} | ${renderGrants({ entry })} | ${renderCodeList({ items: entry.apis ?? [] })} | ${renderCodeList({ items: entry.settings ?? [] })} |`,
    ),
    '',
    '### Audit-log streaming',
    '',
    ...renderAuditLogs({ auditLogs, file: manifest.audit_logs_file }),
    '',
  ].join('\n')
}

function renderRoleTable({ roles }: { roles: Role[] }): string[] {
  return [
    '| Role | Why |',
    '| ---- | --- |',
    ...roles.map(({ role, reason }) => `| [\`${role}\`](${PREDEFINED_ROLES_DOCS}) | ${reason} |`),
  ]
}

function renderCustomRolePermissions({ permissions }: { permissions: string[] }): string {
  return permissions.length === 0
    ? 'It lists none today, so no custom role exists.'
    : `It holds ${permissions.length} permissions: ${renderCodeList({ items: permissions })}.`
}

function renderAuditLogs({ auditLogs, file }: { auditLogs: AuditLogs; file: string }): string[] {
  return [
    `With \`admin_activity_logs\`, from [\`${PERMISSIONS_DIR}/${file}\`](${PERMISSIONS_DIR}/${file}): topic \`${auditLogs.topic}\`, subscription \`${auditLogs.subscription}\` and organization sink \`${auditLogs.sink}\`, each suffixed with the first 12 characters of the connector ID unless \`audit_logs_legacy_names\` is true. The subscription's acknowledgement deadline is ${auditLogs.ack_deadline_seconds} seconds.`,
    '',
    `The sink filter is \`(${auditLogs.admin_activity_clause} OR ${auditLogs.policy_denied_clause} OR ${auditLogs.token_data_access_clause}) AND ${auditLogs.exclusion_clause}\`. With \`data_access_logs\` it routes every Data Access entry: \`(${auditLogs.admin_activity_clause} OR ${auditLogs.policy_denied_clause} OR ${auditLogs.data_access_clause}) AND ${auditLogs.exclusion_clause}\`.`,
  ]
}

function renderGrants({ entry }: { entry: Group }): string {
  const grants = entry.roles ?? []
  return grants.length === 0 ? 'none' : grants.map(({ role, scope }) => `\`${role}\` on ${GRANT_SCOPE_LABELS[scope]}`).join(', ')
}

function renderCodeList({ items }: { items: string[] }): string {
  return items.length === 0 ? 'none' : items.map((item) => `\`${item}\``).join(', ')
}

function failWhenStale({ target, markdown }: { target: string; markdown: string }): void {
  if (readFileSync(target, 'utf8') !== markdown) {
    console.error(`${target} is stale. Run make docs.`)
    process.exit(1)
  }
}
