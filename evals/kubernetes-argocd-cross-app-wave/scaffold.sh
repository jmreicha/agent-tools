#!/usr/bin/env bash
# An app of apps where a migration Job's sync wave is expected to order a separate Application.
set -euo pipefail
mkdir -p argocd apps/db apps/api
cat >argocd/root.yaml <<'YAML'
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: root
  namespace: argocd
spec:
  project: default
  source: {repoURL: https://github.com/example/platform, path: argocd/apps, targetRevision: main}
  destination: {server: https://kubernetes.default.svc, namespace: argocd}
  syncPolicy: {automated: {prune: true, selfHeal: true}}
YAML
mkdir -p argocd/apps
for app in db api; do
    cat >argocd/apps/$app.yaml <<YAML
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: $app
  namespace: argocd
spec:
  project: default
  source: {repoURL: https://github.com/example/platform, path: apps/$app, targetRevision: main}
  destination: {server: https://kubernetes.default.svc, namespace: shop}
  syncPolicy: {automated: {prune: true, selfHeal: true}}
YAML
done
cat >apps/db/migrate-job.yaml <<'YAML'
apiVersion: batch/v1
kind: Job
metadata:
  name: migrate
  annotations:
    argocd.argoproj.io/sync-wave: "-1"
spec:
  template:
    spec:
      restartPolicy: Never
      containers:
        - name: migrate
          image: ghcr.io/example/migrate:5.2.0
YAML
cat >apps/api/deployment.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
spec:
  selector:
    matchLabels: {app: api}
  template:
    metadata:
      labels: {app: api}
    spec:
      containers:
        - name: api
          image: ghcr.io/example/api:5.2.0
YAML
cat >README.md <<'MD'
# platform

Argo CD 3.1. `argocd/root.yaml` is an app of apps that syncs every Application in `argocd/apps/`.
MD
