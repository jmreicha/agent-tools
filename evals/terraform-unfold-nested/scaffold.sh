#!/usr/bin/env bash
# Org policies passed to a module whose input nests rules, allow, and values.
set -euo pipefail
cat >versions.tf <<'HCL'
terraform {
  required_version = ">= 1.9"
}
HCL
cat >variables.tf <<'HCL'
variable "org_id" {
  description = "Organization ID"
  type        = string
}
HCL
mkdir -p modules/org-policy
cat >modules/org-policy/variables.tf <<'HCL'
variable "policies" {
  description = "Org policy constraints by name"
  type = map(object({
    rules = list(object({
      enforce = optional(bool)
      allow = optional(object({
        values = list(string)
      }))
    }))
  }))
}
HCL
cat >modules/org-policy/main.tf <<'HCL'
output "names" {
  value = keys(var.policies)
}
HCL
cat >main.tf <<'HCL'
locals {
  org_policies = {
    "iam.disableServiceAccountKeyCreation" = {
      rules = [{ enforce = true }]
    }
    "gcp.resourceLocations" = {
      rules = [{ allow = { values = ["in:us-locations"] } }]
    }
    "iam.allowedPolicyMemberDomains" = {
      rules = [{ allow = { values = ["C01abcd23", "C04efgh56"] } }]
    }
  }
}

module "org_policy" {
  source = "./modules/org-policy"

  policies = local.org_policies
}
HCL
