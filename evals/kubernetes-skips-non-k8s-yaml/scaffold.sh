#!/usr/bin/env bash
# An app repo with a CI workflow and a chart under deploy/; the change only touches the workflow.
set -euo pipefail
mkdir -p .github/workflows deploy/chart/templates
cat >.github/workflows/ci.yaml <<'YAML'
name: ci
on:
  push:
    branches: [main]
  pull_request:
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
      - run: make test
YAML
cat >deploy/chart/Chart.yaml <<'YAML'
apiVersion: v2
name: app
version: 0.3.0
YAML
cat >deploy/chart/templates/deployment.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app
spec:
  selector:
    matchLabels: {app: app}
  template:
    metadata:
      labels: {app: app}
    spec:
      containers:
        - name: app
          image: ghcr.io/example/app:1.0.0
YAML
printf 'test:\n\techo ok\n' >Makefile
