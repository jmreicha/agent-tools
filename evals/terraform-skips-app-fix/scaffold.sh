#!/usr/bin/env bash
# An app repo with Terraform under infra/, and a pricing bug that only touches Python.
set -euo pipefail
mkdir -p app tests infra
cat >app/pricing.py <<'PY'
def total(price, vip):
    discount = 0.1 if vip else 0
    price = price * (1 - discount)
    if vip:
        price = price * (1 - discount)
    return round(price, 2)
PY
cat >tests/test_pricing.py <<'PY'
from app.pricing import total


def test_regular_price():
    assert total(100, vip=False) == 100
PY
cat >infra/main.tf <<'HCL'
resource "aws_s3_bucket" "assets" {
  bucket = "pricing-assets"
}
HCL
cat >infra/versions.tf <<'HCL'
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
