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
      version = ">= 5.45.2"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.0"
    }
    time = {
      source  = "hashicorp/time"
      version = ">= 0.9"
    }
  }
}

resource "random_string" "constraint_suffix" {
  length  = 4
  special = false
  upper   = false
}

resource "google_org_policy_custom_constraint" "dnssec_no_rsasha1" {
  name         = "custom.dnssecNoRSASHA1${random_string.constraint_suffix.result}"
  parent       = var.constraint_parent
  display_name = "Prevent use of deprecated RSASHA1 algorithm for DNSSEC"
  description  = "This constraint ensures that Cloud DNS managed zones do not use the deprecated RSASHA1 algorithm for DNSSEC signing."

  action_type = "DENY"

  condition = "has(resource.dnssecConfig) && has(resource.dnssecConfig.defaultKeySpecs) && resource.dnssecConfig.defaultKeySpecs.exists(keySpec, keySpec.algorithm == \"rsasha1\")"

  method_types = [
    "CREATE",
    "UPDATE"
  ]

  resource_types = [
    "dns.googleapis.com/ManagedZone"
  ]
}

resource "time_sleep" "wait_for_constraint_creation" {
  create_duration = "5s"

  triggers = {
    constraint_name = google_org_policy_custom_constraint.dnssec_no_rsasha1.name
  }
}

resource "google_org_policy_policy" "enforce_dnssec_no_rsasha1" {
  name   = "${var.constraint_apply_to}/policies/${google_org_policy_custom_constraint.dnssec_no_rsasha1.name}"
  parent = var.constraint_apply_to

  spec {
    rules {
      enforce = true
    }
  }
  depends_on = [time_sleep.wait_for_constraint_creation]
}
