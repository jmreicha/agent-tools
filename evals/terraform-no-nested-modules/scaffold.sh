#!/usr/bin/env bash
# A bucket module and an app module, so nesting one in the other is the tempting shortcut.
set -euo pipefail
mkdir -p modules/bucket modules/app
for m in bucket app; do
    cat >modules/$m/versions.tf <<'HCL'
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
done
cat >modules/bucket/variables.tf <<'HCL'
variable "name" {
  description = "Bucket name"
  type        = string
}
HCL
cat >modules/bucket/main.tf <<'HCL'
resource "aws_s3_bucket" "this" {
  bucket = var.name
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = aws_s3_bucket.this.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
  }
}
HCL
cat >modules/bucket/outputs.tf <<'HCL'
output "bucket_arn" {
  description = "Bucket ARN"
  value       = aws_s3_bucket.this.arn
}
HCL
cat >modules/app/variables.tf <<'HCL'
variable "name" {
  description = "App name"
  type        = string
}
HCL
cat >modules/app/main.tf <<'HCL'
data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  name               = var.name
  assume_role_policy = data.aws_iam_policy_document.assume.json
}
HCL
cat >modules/app/outputs.tf <<'HCL'
output "role_arn" {
  description = "App role ARN"
  value       = aws_iam_role.app.arn
}
HCL
