#!/usr/bin/env bash
# A GitOps repo with no layout yet, so nothing shows the agent where apps go.
set -euo pipefail
cat >README.md <<'MD'
# clusters

Argo CD deploys our one cluster, `lab`, from the `main` branch of https://github.com/example/clusters.git. Kubernetes 1.34.

Argo CD is installed from its Helm chart in the `argocd` namespace, next to the Applications for cert-manager and Cilium.
MD
