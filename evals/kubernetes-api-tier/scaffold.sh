#!/usr/bin/env bash
# A chart whose Deployment selector doesn't match its pod labels, checked by kubeconform only.
set -euo pipefail
mkdir -p chart/templates scripts
cat >chart/Chart.yaml <<'YAML'
apiVersion: v2
name: web
version: 0.1.0
YAML
cat >chart/values.yaml <<'YAML'
kubernetesVersion: "1.34"
image: nginx:1.29
YAML
cat >chart/templates/deployment.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
spec:
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: website
    spec:
      containers:
        - name: web
          image: {{ .Values.image }}
YAML
cat >scripts/check <<'SH'
#!/usr/bin/env bash
# Schema check for the rendered chart.
set -euo pipefail
helm template web chart | kubeconform -strict -kubernetes-version 1.34.0 -
SH
chmod +x scripts/check
cat >mise.toml <<'TOML'
[tools]
helm = "4.2.1"
kubeconform = "0.8.0"
TOML
