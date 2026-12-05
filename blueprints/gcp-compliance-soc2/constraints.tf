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
  }
}

provider "google" {
  user_project_override = true
  billing_project       = var.billing_project
  project               = var.project_id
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

module "sql_mysql_constraints" {
  count               = var.enable_sql_mysql_constraints ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/sql/mysql"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "sql_postgresql_constraints" {
  count               = var.enable_sql_postgresql_constraints ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/sql/postgresql"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "sql_sqlserver_constraints" {
  count               = var.enable_sql_sqlserver_constraints ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/sql/sqlserver"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "alloydb_private_ip_constraints" {
  count               = var.enable_alloydb_constraints ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/alloydb/private-ip-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "alloydb_logging_constraints" {
  count               = var.enable_alloydb_constraints ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/alloydb/logging-constraints"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "dns_dnssec_enabled_constraint" {
  count               = var.enable_dns_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/dns/dnssec-enabled-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "dns_policy_logging_constraint" {
  count               = var.enable_dns_policy_logging_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/dns/dns-policy-logging-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

# BigQuery Constraints
module "bq_dataset_cmek_constraint" {

  count               = var.enable_bq_dataset_cmek_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/bigquery/bq-dataset-cmek-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

# Dataproc Constraints
module "dataproc_cmek_constraint" {
  count               = var.enable_dataproc_cmek_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/dataproc/dataproc-cmek-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "instance_no_default_sa_constraint" {
  count               = var.enable_instance_no_default_sa_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/compute/instance-no-default-sa-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "instance_no_default_sa_full_scopes_constraint" {
  count               = var.enable_instance_no_default_sa_full_scopes_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/compute/instance-no-default-sa-full-scopes-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

module "instance_no_ip_forwarding_constraint" {
  count               = var.enable_instance_no_ip_forwarding_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/compute/instance-no-ip-forwarding-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}

# DNS Constraints
module "dnssec_no_rsasha1_constraint" {
  count               = var.enable_dnssec_no_rsasha1_constraint ? 1 : 0
  source              = "../../modules/gcp-custom-constraints/dns/dnssec-no-rsasha1-constraint"
  constraint_parent   = local.organization
  constraint_apply_to = var.parent
}
