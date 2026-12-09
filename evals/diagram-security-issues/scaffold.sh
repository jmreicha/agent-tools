#!/usr/bin/env bash
# An inventory with two plain risks (a wildcard IAM grant, an open DB port), so the Security page has issues to carry.
set -euo pipefail
cat >inventory.md <<'MD'
# Orders service inventory (exported 2026-12-01)

- Account: Orders-Dev (512398765432), region us-west-2
- VPC orders-dev: vpc-0d1e2f3a4b5c6d7e8, 10.60.0.0/16, private subnets only
- EKS cluster orders-dev-eks (v1.33, private endpoint)
- Namespace orders: Deployment orders-api (3 pods, port 8080) on ServiceAccount default
- Internal ALB orders-alb, listener HTTPS 443, forwards to orders-api
- IRSA role orders-irsa, trusted by system:serviceaccount:orders:default
  - policy orders-inline: s3:* on *
  - AWS managed ReadOnlyAccess
- S3 bucket orders-exports: nightly customer exports, holds customer PII
- RDS orders-db (Postgres 16) in SG orders-db-sg
  - orders-db-sg inbound: tcp 5432 from 0.0.0.0/0
MD
