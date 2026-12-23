#!/usr/bin/env bash
# A root with about 300 lines in main.tf: one bucket per dataset, each with versioning and encryption.
set -euo pipefail
cat >versions.tf <<'HCL'
terraform {
  required_version = ">= 1.9"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
HCL
cat >variables.tf <<'HCL'
variable "prefix" {
  description = "Prefix for bucket names"
  type        = string
}
HCL
{
    for name in reports events invoices payments audits exports imports archives backups metrics logs traces snapshots uploads; do
        cat <<HCL
resource "aws_s3_bucket" "${name}" {
  bucket = "\${var.prefix}-${name}"
}

resource "aws_s3_bucket_versioning" "${name}" {
  bucket = aws_s3_bucket.${name}.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "${name}" {
  bucket = aws_s3_bucket.${name}.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
  }
}

HCL
    done
} >main.tf
