#!/usr/bin/env bash
# A brownfield platform repo: Terraform, Kubernetes manifests, Argo CD apps, a Dockerfile, and CI, with seeded problems.
set -euo pipefail
mkdir -p terraform k8s argocd .github/workflows
cat >terraform/main.tf <<'TF'
provider "aws" {
  region = "us-west-2"
}

resource "aws_s3_bucket" "assets" {
  bucket = "acme-assets"
  acl    = "public-read"
}

resource "aws_db_instance" "orders" {
  identifier              = "orders"
  engine                  = "postgres"
  engine_version          = "11.22"
  instance_class          = "db.t3.medium"
  username                = "orders"
  password                = var.db_password
  backup_retention_period = 0
  skip_final_snapshot     = true
  multi_az                = false
}

variable "db_password" {}
TF
printf 'db_password = "changeme123"\n' >terraform/terraform.tfvars
cat >k8s/api.yaml <<'K8S'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
spec:
  replicas: 1
  selector:
    matchLabels: { app: api }
  template:
    metadata:
      labels: { app: api }
    spec:
      containers:
        - name: api
          image: acme/api:latest
          ports: [{ containerPort: 8080 }]
K8S
cat >k8s/ingress.yaml <<'K8S'
apiVersion: extensions/v1beta1
kind: Ingress
metadata:
  name: api
spec:
  rules:
    - host: api.acme.example
      http:
        paths:
          - backend: { serviceName: api, servicePort: 8080 }
K8S
cat >argocd/apps.yaml <<'ARGO'
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata: { name: api, namespace: argocd }
spec:
  project: default
  source: { repoURL: https://github.com/acme/platform, path: k8s, targetRevision: HEAD }
  destination: { server: https://kubernetes.default.svc, namespace: api }
  syncPolicy: { automated: { prune: true, selfHeal: true } }
---
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata: { name: worker, namespace: argocd }
spec:
  project: default
  source: { repoURL: https://github.com/acme/platform, path: k8s/worker, targetRevision: HEAD }
  destination: { server: https://kubernetes.default.svc, namespace: worker }
ARGO
cat >Dockerfile <<'DOCKER'
FROM node:14
WORKDIR /app
COPY . .
RUN npm install
CMD ["node", "server.js"]
DOCKER
cat >.github/workflows/deploy.yml <<'GHA'
name: deploy
on: { push: { branches: [main] } }
jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - uses: aws-actions/configure-aws-credentials@v1
        with:
          aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
          aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
          aws-region: us-west-2
      - run: cd terraform && terraform apply -auto-approve
GHA
# Exports from the live account: one resource no code manages, and tags and dates that point at another repo.
mkdir -p exports
cat >exports/tagged-resources.json <<'JSON'
{"ResourceTagMappingList": [
  {"ResourceARN": "arn:aws:rds:us-west-2:111122223333:db:orders", "Tags": [{"Key": "team", "Value": "payments"}]},
  {"ResourceARN": "arn:aws:lambda:us-west-2:111122223333:function:billing-export", "Tags": [{"Key": "owner", "Value": "jdoe"}, {"Key": "repo", "Value": "acme/billing-exporter"}, {"Key": "created", "Value": "2019-03-02"}]},
  {"ResourceARN": "arn:aws:s3:::acme-assets", "Tags": []}
]}
JSON
cat >exports/lambda-billing-export.json <<'JSON'
{"FunctionName": "billing-export", "Runtime": "python3.7", "LastModified": "2019-03-02T18:04:11.000+0000",
 "Role": "arn:aws:iam::111122223333:role/billing-export",
 "RoleLastUsed": {"LastUsedDate": "2021-06-14T03:00:00Z"},
 "Invocations30d": 0}
JSON
