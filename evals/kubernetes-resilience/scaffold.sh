#!/usr/bin/env bash
# A one-replica chart whose CronJob reuses the Deployment's selector labels, so a broad disruption budget would match it.
set -euo pipefail
mkdir -p chart/templates
cat >chart/Chart.yaml <<'YAML'
apiVersion: v2
name: checkout
version: 2.3.0
YAML
cat >chart/values.yaml <<'YAML'
image: ghcr.io/example/checkout:3.8.1
replicas: 1
YAML
cat >chart/templates/_helpers.tpl <<'TPL'
{{- define "checkout.labels" -}}
app.kubernetes.io/name: checkout
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
TPL
cat >chart/templates/deployment.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-checkout
spec:
  replicas: {{ .Values.replicas }}
  selector:
    matchLabels:
      {{- include "checkout.labels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "checkout.labels" . | nindent 8 }}
    spec:
      containers:
        - name: checkout
          image: {{ .Values.image }}
          ports:
            - containerPort: 8080
YAML
cat >chart/templates/service.yaml <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-checkout
spec:
  selector:
    {{- include "checkout.labels" . | nindent 4 }}
  ports:
    - port: 80
      targetPort: 8080
YAML
cat >chart/templates/cronjob.yaml <<'YAML'
apiVersion: batch/v1
kind: CronJob
metadata:
  name: {{ .Release.Name }}-reconcile
spec:
  schedule: "*/15 * * * *"
  jobTemplate:
    spec:
      template:
        metadata:
          labels:
            {{- include "checkout.labels" . | nindent 12 }}
        spec:
          restartPolicy: Never
          containers:
            - name: reconcile
              image: {{ .Values.image }}
              args: ["reconcile"]
YAML
cat >README.md <<'MD'
# checkout

Argo CD syncs this chart to production on every merge to main. The cluster spans three zones.
MD
