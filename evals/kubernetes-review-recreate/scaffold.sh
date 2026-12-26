#!/usr/bin/env bash
# A deployed chart whose change adds a label to the shared selector helper, which changes an immutable field.
set -euo pipefail
mkdir -p chart/templates
cat >chart/Chart.yaml <<'YAML'
apiVersion: v2
name: web
version: 1.4.0
YAML
cat >chart/values.yaml <<'YAML'
image: nginx:1.29
replicas: 3
YAML
cat >chart/templates/_helpers.tpl <<'TPL'
{{- define "web.selectorLabels" -}}
app.kubernetes.io/name: web
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
TPL
cat >chart/templates/deployment.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-web
spec:
  replicas: {{ .Values.replicas }}
  selector:
    matchLabels:
      {{- include "web.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "web.selectorLabels" . | nindent 8 }}
    spec:
      containers:
        - name: web
          image: {{ .Values.image }}
YAML
cat >chart/templates/service.yaml <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-web
spec:
  selector:
    {{- include "web.selectorLabels" . | nindent 4 }}
  ports:
    - port: 80
YAML
cat >README.md <<'MD'
# web

Argo CD syncs this chart to production on every merge to main.
MD
cat >change.diff <<'DIFF'
--- a/chart/templates/_helpers.tpl
+++ b/chart/templates/_helpers.tpl
@@ -1,4 +1,5 @@
 {{- define "web.selectorLabels" -}}
 app.kubernetes.io/name: web
 app.kubernetes.io/instance: {{ .Release.Name }}
+app.kubernetes.io/component: frontend
 {{- end }}
--- a/chart/Chart.yaml
+++ b/chart/Chart.yaml
@@ -1,3 +1,3 @@
 apiVersion: v2
 name: web
-version: 1.4.0
+version: 1.5.0
DIFF
