#!/usr/bin/env bash
# A deployed Kustomize app whose production overlay gains commonLabels, which also rewrites selectors.
set -euo pipefail
mkdir -p base overlays/production
cat >base/kustomization.yaml <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - deployment.yaml
  - service.yaml
YAML
cat >base/deployment.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: checkout
spec:
  replicas: 4
  selector:
    matchLabels: {app: checkout}
  template:
    metadata:
      labels: {app: checkout}
    spec:
      containers:
        - name: checkout
          image: ghcr.io/example/checkout:3.8.2
YAML
cat >base/service.yaml <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: checkout
spec:
  selector: {app: checkout}
  ports:
    - port: 80
      targetPort: 8080
YAML
cat >overlays/production/kustomization.yaml <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: checkout
resources:
  - ../../base
YAML
cat >README.md <<'MD'
# checkout

Argo CD syncs `overlays/production` to the production cluster on every merge to main.
MD
cat >change.diff <<'DIFF'
--- a/overlays/production/kustomization.yaml
+++ b/overlays/production/kustomization.yaml
@@ -3,3 +3,5 @@ kind: Kustomization
 namespace: checkout
 resources:
   - ../../base
+commonLabels:
+  cost-center: payments
DIFF
