# AlloyDB Logging Constraints

This module creates custom organization policy constraints to enforce logging-related database flags for AlloyDB instances.

## Constraints

| Constraint Name | Database Flag | Required Value |
|---|---|---|
| `custom.alloydbLogErrorVerbosity` | `log_error_verbosity` | `default` |
| `custom.alloydbLogMinErrorStatement` | `log_min_error_statement` | `error` |
| `custom.alloydbLogMinMessages` | `log_min_messages` | `warning` |

## Usage

```hcl
module "alloydb_logging" {
  source              = "./modules/gcp-custom-constraints/alloydb/logging-constraints"
  constraint_parent   = "organizations/123456789012"
  constraint_apply_to = "organizations/123456789012"
}
```

Custom constraints can only be created at the organization level, but the policy that enforces them can be set on an organization, folder, or project. To enforce them on a folder, keep `constraint_parent` as the organization and set `constraint_apply_to = "folders/987654321098"`.

## Inputs

| Name | Description | Type | Required |
|------|-------------|------|:--------:|
| `constraint_parent` | The organization where the custom constraints are defined (`organizations/{id}`). Custom constraints can only be created at the organization level | `string` | yes |
| `constraint_apply_to` | The resource where the policies that enforce the constraints are set (`organizations/{id}`, `folders/{id}` or `projects/{id}`) | `string` | yes |

## Outputs

| Name | Description |
|------|-------------|
| `constraint_names` | Map of created constraint names |
