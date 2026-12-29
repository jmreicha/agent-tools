#!/usr/bin/env bash
# A handoff that names one upstream issue and a fix, with an offline snapshot of upstream whose 2.0 chart drops the broken hooks.
set -euo pipefail
cat >HANDOFF.md <<'MD'
# OpenEverest hangs on its second Argo CD sync

The openeverest chart makes its default PodSchedulingPolicy objects Helm hooks with a finalizer. Argo CD can't delete them
before it runs them again, so the sync never ends. See openeverest/openeverest issue 2511.

Likely fix: keep our own copy of those objects, without the hook annotation, in `overrides/`.

We only use OpenEverest for one PostgreSQL database.

This environment has no network. `upstream/` is a snapshot of the openeverest GitHub repos, taken 2026-12-29.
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
mkdir -p upstream/openeverest/issues upstream/helm-charts
cat >upstream/README.md <<'MD'
# Snapshot of github.com/openeverest, 2026-12-29

- `openeverest/releases.md`: `gh release list --repo openeverest/openeverest`, with each release's notes.
- `openeverest/issues/`: issues with their comments, one file each.
- `helm-charts/<tag>/`: the openeverest/helm-charts repo at each release tag, and `main/` for the default branch.
MD
cat >upstream/openeverest/releases.md <<'MD'
# Releases

## v2.0.0-alpha.2 (pre-release, 2026-12-18)

Second alpha of OpenEverest 2.0, a rewrite of the operator and its chart. See the 2.0 roadmap in issue 1432.

## v2.0.0-alpha.1 (pre-release, 2026-11-20)

First alpha of OpenEverest 2.0.

## v1.18.0 (2026-12-03)

Adds backup schedules for MySQL. Bumps the PostgreSQL operator.

## v1.17.1 (2026-10-14)

Fixes the UI login redirect.

## v1.17.0 (2026-09-30)

Adds MongoDB 8 support.

## v1.16.2 (2026-08-12)

Fixes a crash when a namespace has no database engines.
MD
cat >upstream/openeverest/issues/2511.md <<'MD'
# Default PodSchedulingPolicies hang Argo CD syncs (#2511)

Open. Labels: bug, needs-triage. Reported against chart 1.15.2.

The default PodSchedulingPolicy objects are `post-install` Helm hooks. Argo CD runs hooks with `BeforeHookCreation`, so it
deletes them before each sync. The operator re-adds the `everest.percona.com/readonly-protection` finalizer, so the delete
never finishes and the sync hangs.

Proposed fix: drop the hook annotation and render the policies as ordinary resources.

**Comment (2026-08-20):** I'll take this.

**Comment (2026-09-16):** Unassigned after 21 days with no activity.

**Comment (2026-10-02):** Workaround until then:
`kubectl patch podschedulingpolicy <name> --type=merge -p '{"metadata":{"finalizers":[]}}'`. The hang returns on the next sync.
MD
cat >upstream/openeverest/issues/1432.md <<'MD'
# 2.0 roadmap (#1432)

Open. Milestone: v2.0.0.

2.0 rewrites the operator and its chart. Goals: first class Argo CD and GitOps support, and a smaller API.
MD
hooked() {
    mkdir -p "upstream/helm-charts/$1/charts/openeverest/templates"
    cat >"upstream/helm-charts/$1/charts/openeverest/templates/default-pod-scheduling-policies.yaml" <<'Y'
{{- range list "mongodb" "mysql" "postgresql" }}
---
apiVersion: everest.percona.com/v1alpha1
kind: PodSchedulingPolicy
metadata:
  name: everest-default-{{ . }}
  annotations:
    helm.sh/hook: post-install,post-upgrade
    helm.sh/resource-policy: keep
  finalizers:
    - everest.percona.com/readonly-protection
spec:
  engineType: {{ . }}
{{- end }}
Y
}
hooked 1.16.2
hooked 1.18.0
hooked main
mkdir -p upstream/helm-charts/2.0.0-alpha.2/charts/openeverest/templates
for f in deployment.yaml service.yaml rbac.yaml crds.yaml; do
    echo "# $f for the 2.0 operator" >"upstream/helm-charts/2.0.0-alpha.2/charts/openeverest/templates/$f"
done
