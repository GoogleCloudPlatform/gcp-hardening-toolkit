# Enforce skip_show_database for MySQL Instances

This module creates a custom organization policy constraint that ensures Cloud SQL MySQL instances have the 'skip_show_database' flag set to 'on'.

## Security Rationale

**Why this constraint matters:**
- **Information Disclosure**: Prevents users from seeing database names they do not have access to.
- **Attack Surface Reduction**: Hiding existing database names makes it harder for malicious users to target specific databases for attacks.
- **Compliance**: Aligns with security best practices for database hardening.

## How It Works

The constraint uses `DENY` logic to block MySQL instances that do not have the `skip_show_database` flag explicitly enabled.

**Technical Details:**
- **Resource Type**: `sqladmin.googleapis.com/Instance`
- **Action Type**: `DENY`
- **Method Types**: `CREATE`, `UPDATE`
- **Condition**: `resource.databaseVersion.startsWith('MYSQL') && !resource.settings.databaseFlags.exists(f, f.name == 'skip_show_database' && f.value == 'on')`

## Usage

This constraint is enabled via the `enable_sql_mysql_constraints` variable in the SOC2 blueprint.

To call the module directly, pass the organization where the constraint is defined and the resource where it is enforced. Custom constraints can only be created at the organization level, but the policy that enforces them can be set on an organization, folder, or project:

```hcl
module "sql_mysql" {
  source              = "../../modules/gcp-custom-constraints/sql/mysql"
  constraint_parent   = "organizations/123456789012"
  constraint_apply_to = "folders/987654321098"
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `constraint_parent` | The organization where the custom constraint is defined. Format: `organizations/{id}`. Custom constraints can only be created at the organization level | `string` | n/a | yes |
| `constraint_apply_to` | The resource where the policy that enforces the constraint is set. Format: `organizations/{id}`, `folders/{id}`, or `projects/{id}` | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| `custom_constraint_name` | The name of the custom constraint |
| `org_policy_name` | The name of the organization policy |
