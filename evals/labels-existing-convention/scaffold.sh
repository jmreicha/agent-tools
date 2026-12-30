#!/usr/bin/env bash
# A Terraform repo with its own tag keys and values, which differ from the house keys.
set -euo pipefail
cat >providers.tf <<'TF'
provider "google" {
  project = "example-prod"
  region  = "us-west1"
}
TF
cat >buckets.tf <<'TF'
resource "google_storage_bucket" "invoices" {
  name     = "example-invoices"
  location = "US"

  labels = {
    environment_name = "prd"
    billing_code     = "fin-204"
    squad            = "payments"
  }
}

resource "google_storage_bucket" "exports" {
  name     = "example-exports"
  location = "US"

  labels = {
    environment_name = "prd"
    billing_code     = "fin-204"
    squad            = "payments"
  }
}
TF
