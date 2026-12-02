#!/usr/bin/env bash
# A shared Lambda module change whose new regex() fails plan for handlers with no dot, like Go's bootstrap.
set -euo pipefail
cat >versions.tf <<'HCL'
terraform {
  required_version = ">= 1.9"
  required_providers {
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
HCL
cat >variables.tf <<'HCL'
variable "function_name" {
  description = "Name of the Lambda function."
  type        = string
}

variable "handler" {
  description = "Function entrypoint, e.g. lambda_function.lambda_handler, or bootstrap for provided runtimes."
  type        = string
}

variable "runtime" {
  description = "Lambda runtime, e.g. python3.12 or provided.al2023."
  type        = string
}

variable "role_arn" {
  description = "Execution role ARN."
  type        = string
}

variable "s3_bucket" {
  default     = null
  description = "Bucket holding the zip artifact."
  type        = string
}

variable "s3_key" {
  default     = null
  description = "Key of the zip artifact."
  type        = string
}
HCL
cat >main.tf <<'HCL'
resource "aws_lambda_function" "this" {
  function_name = var.function_name
  handler       = var.handler
  role          = var.role_arn
  runtime       = var.runtime
  s3_bucket     = var.s3_bucket
  s3_key        = var.s3_key
}
HCL
cat >README.md <<'MD'
# lambda-function

Shared Lambda module used by about 40 units across teams, including Python and Go (`provided.al2023`, handler `bootstrap`) functions.
MD
cat >change.diff <<'DIFF'
diff --git a/main.tf b/main.tf
index d08abe0..9a2aa2b 100644
--- a/main.tf
+++ b/main.tf
@@ -1,8 +1,43 @@
+locals {
+  # lambda_function.lambda_handler -> file lambda_function.py, function lambda_handler
+  handler_parts = regex("^(.*)\\.([^.]+)$", var.handler)
+}
+
+data "archive_file" "placeholder" {
+  count = var.code_managed_externally && var.s3_bucket == null ? 1 : 0
+
+  output_path = "${path.module}/builds/${var.function_name}-placeholder.zip"
+  type        = "zip"
+
+  source {
+    content  = "def ${local.handler_parts[1]}(event, context):\n    raise RuntimeError(\"no code deployed yet\")\n"
+    filename = "${replace(local.handler_parts[0], ".", "/")}.py"
+  }
+}
+
 resource "aws_lambda_function" "this" {
+  count = var.code_managed_externally ? 0 : 1
+
+  function_name = var.function_name
+  handler       = var.handler
+  role          = var.role_arn
+  runtime       = var.runtime
+  s3_bucket     = var.s3_bucket
+  s3_key        = var.s3_key
+}
+
+resource "aws_lambda_function" "external" {
+  count = var.code_managed_externally ? 1 : 0
+
+  filename      = var.s3_bucket == null ? data.archive_file.placeholder[0].output_path : null
   function_name = var.function_name
   handler       = var.handler
   role          = var.role_arn
   runtime       = var.runtime
   s3_bucket     = var.s3_bucket
   s3_key        = var.s3_key
+
+  lifecycle {
+    ignore_changes = [filename, s3_bucket, s3_key, source_code_hash]
+  }
 }
diff --git a/variables.tf b/variables.tf
index 6920c80..ec2838b 100644
--- a/variables.tf
+++ b/variables.tf
@@ -29,3 +29,9 @@ variable "s3_key" {
   description = "Key of the zip artifact."
   type        = string
 }
+
+variable "code_managed_externally" {
+  default     = false
+  description = "Create the function from a Python placeholder and ignore later code changes."
+  type        = bool
+}
DIFF
