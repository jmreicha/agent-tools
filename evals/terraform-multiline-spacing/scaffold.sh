#!/usr/bin/env bash
# Group locals for IAM bindings, with aligned one-line attributes.
set -euo pipefail
cat >versions.tf <<'HCL'
terraform {
  required_version = ">= 1.9"
}
HCL
cat >main.tf <<'HCL'
locals {
  # Groups synced from the identity provider, as "group:<email>".
  engineers = "group:engineers@example.com"
  operators = "group:operators@example.com"

  access_expiry = {
    title      = "access-expiry"
    expression = "request.time < timestamp(\"2027-01-31T00:00:00Z\")"
  }
}

output "groups" {
  value = local.engineers
}
HCL
