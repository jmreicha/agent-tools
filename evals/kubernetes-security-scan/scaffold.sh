#!/usr/bin/env bash

# A chart that passes kubeconform, where one values file turns on a ClusterRole that allows everything.

set -euo pipefail

mkdir -p chart/templates scripts tests/fixtures

cat >chart/Chart.yaml <<'YAML'
apiVersion: v2
name: web
version: 0.1.0
YAML
cat >chart/values.yaml <<'YAML'
image: ghcr.io/acme/web:1.2.3
rbac:
  enabled: false
YAML
printf 'rbac:\n  enabled: false\n' >tests/fixtures/minimal.yaml
printf 'rbac:\n  enabled: true\n' >tests/fixtures/prod.yaml
cat >chart/templates/deployment.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  namespace: web
spec:
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      serviceAccountName: web
      securityContext:
        runAsNonRoot: true
        runAsUser: 10001
        runAsGroup: 10001
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: web
          image: {{ .Values.image }}
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: [ALL]
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
            limits:
              cpu: 100m
              memory: 64Mi
YAML
cat >chart/templates/rbac.yaml <<'YAML'
apiVersion: v1
kind: ServiceAccount
metadata:
  name: web
  namespace: web
{{- if .Values.rbac.enabled }}
---
# The web app lists ConfigMaps in every namespace to build its menu.
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: web
rules:
  - apiGroups: ["*"]
    resources: ["*"]
    verbs: ["*"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: web
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: web
subjects:
  - kind: ServiceAccount
    name: web
    namespace: web
{{- end }}
YAML
cat >scripts/check <<'SH'
#!/usr/bin/env bash

# Schema check for the chart, once per fixture. CI runs it.
# Usage: scripts/check

set -euo pipefail

for fixture in tests/fixtures/*.yaml; do
  echo "==> $fixture"
  helm template web chart --values "$fixture" | kubeconform -strict -kubernetes-version 1.34.0 -
done
SH
chmod +x scripts/check
cat >mise.toml <<'TOML'
[tools]
helm = "4.2.1"
kubeconform = "0.8.0"
TOML
