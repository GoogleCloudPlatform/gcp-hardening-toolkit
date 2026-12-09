/**
 * Copyright 2025 Google LLC
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
terraform {
  required_version = ">= 1.3.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.22.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.14.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.0.0"
    }
  }
}
provider "google" {
  project               = var.project_id
  user_project_override = true
  billing_project       = var.billing_project
}

# Custom constraints can only be defined at the organization level, while the
# policies that enforce them are set on var.parent. The organization is derived
# from var.parent, so no extra input is needed.
locals {
  parent_type = split("/", var.parent)[0]
  parent_id   = split("/", var.parent)[1]
}

data "google_folder" "parent" {
  count               = local.parent_type == "folders" ? 1 : 0
  folder              = var.parent
  lookup_organization = true
}

data "google_project_ancestry" "parent" {
  count   = local.parent_type == "projects" ? 1 : 0
  project = local.parent_id
}

locals {
  project_org_id = try(data.google_project_ancestry.parent[0].org_id, null)

  organization = (
    local.parent_type == "organizations" ? var.parent :
    local.parent_type == "folders" ? one(data.google_folder.parent[*].organization) :
    local.project_org_id != null && local.project_org_id != "" ? "organizations/${local.project_org_id}" : null
  )
}
module "dns_dnssec_enabled_constraint" {

  count = var.enable_dns_constraint ? 1 : 0

  source = "../../modules/gcp-custom-constraints/dns/dnssec-enabled-constraint"

  constraint_parent   = local.organization
  constraint_apply_to = var.parent

}

module "dns_policy_logging_constraint" {

  count = var.enable_dns_policy_logging_constraint ? 1 : 0

  source = "../../modules/gcp-custom-constraints/dns/dns-policy-logging-constraint"

  constraint_parent   = local.organization
  constraint_apply_to = var.parent

}



module "storage_bucket_versioning_constraint" {

  count = var.enable_storage_constraint ? 1 : 0

  source = "../../modules/gcp-custom-constraints/storage/bucket-versioning-constraint"

  constraint_parent   = local.organization
  constraint_apply_to = var.parent

}



module "vpc_private_google_access_constraint" {

  count = var.enable_vpc_private_google_access_constraint ? 1 : 0

  source = "../../modules/gcp-custom-constraints/vpc/private-google-access-constraint"

  constraint_parent   = local.organization
  constraint_apply_to = var.parent

}

module "vpc_custom_mode_vpc_constraint" {

  count = var.enable_vpc_custom_mode_constraint ? 1 : 0

  source = "../../modules/gcp-custom-constraints/vpc/custom-mode-vpc-constraint"

  constraint_parent   = local.organization
  constraint_apply_to = var.parent

}

module "compute_backend_service_logging_constraint" {

  count = var.enable_compute_backend_service_logging_constraint ? 1 : 0

  source = "../../modules/gcp-custom-constraints/compute/backend-service-logging-constraint"

  constraint_parent   = local.organization
  constraint_apply_to = var.parent

}

module "compute_firewall_policy_logging_constraint" {

  count = var.enable_firewall_policy_logging_constraint ? 1 : 0

  source = "../../modules/gcp-custom-constraints/compute/firewall-logging-constraint"

  constraint_parent   = local.organization
  constraint_apply_to = var.parent

}

module "compute_firewall_no_public_access_constraint" {

  count = var.enable_firewall_no_public_access_constraint ? 1 : 0

  source = "../../modules/gcp-custom-constraints/compute/firewall-no-public-access-constraint"

  constraint_parent   = local.organization
  constraint_apply_to = var.parent

}

module "iam_no_public_bindings_constraint" {
  count               = var.enable_iam_no_public_bindings_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/iam/no-public-bindings-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "sql_ssl_enforcement_constraint" {
  count               = var.enable_sql_ssl_enforcement_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/sql/sql-ssl-enforcement-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "storage_locked_retention_constraint" {
  count               = var.enable_storage_locked_retention_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/storage/gcs-locked-retention-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "alloydb_private_ip_constraint" {
  count               = var.enable_alloydb_private_ip_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/alloydb/private-ip-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}
