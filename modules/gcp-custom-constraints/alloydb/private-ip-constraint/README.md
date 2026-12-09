# Enforce Private IP for AlloyDB Instances

This module creates a custom organization policy constraint that ensures all AlloyDB instances use private IP addresses only and do not enable public IP access.

## Security Rationale

**Why this constraint matters:**
- **Network Isolation**: Prevents AlloyDB instances from being exposed to the public internet, reducing attack surface.
- **Compliance**: Meets security requirements that mandate database instances remain within private networks.
- **Defense in Depth**: Ensures database traffic stays within your VPC, protected by firewall rules and private networking.

## How It Works

The constraint uses `DENY` logic to block AlloyDB instances where public IP is explicitly enabled.

**Technical Details:**
- **Resource Type**: `alloydb.googleapis.com/Instance`
- **Action Type**: `DENY`
- **Method Types**: `CREATE`, `UPDATE`
- **Condition**: `resource.networkConfig.enablePublicIp == true`

## Usage

This constraint is enabled via the `enable_alloydb_private_ip_constraint` variable in the blueprint.

To call the module directly, pass the organization where the constraint is defined and the resource where it is enforced. Custom constraints can only be created at the organization level, but the policy that enforces them can be set on an organization, folder, or project:

```hcl
module "alloydb_private_ip" {
  source              = "../../modules/gcp-custom-constraints/alloydb/private-ip-constraint"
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
