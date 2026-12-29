#!/usr/bin/env bash

# A long values file with three clear groups of root keys and no headings.

set -euo pipefail

python3 - >values.yaml <<'PY'
print('''# Values for the lab cluster. Apply with scripts/bootstrap lab.

# Must match the folder name.
clusterName: lab

# API checks run against this version.
kubernetesVersion: "1.34"

# Every node serves the API locally, so the CNI needs no load balancer for it.
apiServerHost: localhost
apiServerPort: 7445

# Announced over L2 on the home network.
lbIpPool: 192.168.10.200/29

# Without it, the cluster tracks main.
gitRevision: v2.1.0

# Argo CD also syncs every other manifest in this folder.
valuesRepo:
  url: https://github.com/acme/lab.git
  path: clusters/lab/values.yaml
  revision: main

# Read-only, because Argo CD only pulls.
valuesRepoToken: lab/repo-token

# Each one listed gets installed.
components:''')
for c in "cilium cert-manager external-secrets external-dns longhorn harbor prometheus grafana loki tempo falco kyverno velero keda".split():
    print(f"  {c}:\n    enabled: true\n    monitor: true\n")
print('''# Used by any component that sets no class of its own.
defaultStorageClass: longhorn''')
PY
