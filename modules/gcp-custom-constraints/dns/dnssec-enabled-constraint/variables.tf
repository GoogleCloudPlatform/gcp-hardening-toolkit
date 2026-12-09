
variable "constraint_parent" {
  type        = string
  description = "The organization where the custom constraint is defined, in the format 'organizations/{organization_id}'. Custom constraints can only be created at the organization level."
}

variable "constraint_apply_to" {
  type        = string
  description = "The resource where the policy that enforces the constraint is set. Must be in the format 'organizations/{organization_id}', 'folders/{folder_id}', or 'projects/{project_id}'."
}
