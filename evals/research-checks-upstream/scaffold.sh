#!/usr/bin/env bash
# A handoff that names one upstream issue and a fix, and says nothing about the rewrite that removes the broken objects.
set -euo pipefail
cat >HANDOFF.md <<'MD'
# OpenEverest hangs on its second Argo CD sync

The openeverest chart makes its default PodSchedulingPolicy objects Helm hooks with a finalizer. Argo CD can't delete them
before it runs them again, so the sync never ends. See openeverest/openeverest issue 2511.

Likely fix: keep our own copy of those objects, without the hook annotation, in `overrides/`.

We only use OpenEverest for one PostgreSQL database.
MD
cat >application.yaml <<'Y'
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: openeverest
  namespace: argocd
spec:
  project: default
  destination:
    server: https://kubernetes.default.svc
    namespace: everest-system
  source:
    repoURL: https://openeverest.github.io/helm-charts
    chart: openeverest
    targetRevision: 1.16.2
Y
