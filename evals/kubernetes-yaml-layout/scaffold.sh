#!/usr/bin/env bash
# An app repo with no YAML yet, so nothing shows the agent which layout to use.
set -euo pipefail
cat >README.md <<'MD'
# thumbnails

Deploys on the platform team's shared Helm chart. Kubernetes 1.34.

- `values.yaml` holds our values for that chart. It accepts these keys: `image.repository`, `image.tag`, `replicaCount`, `host`, `port`, `resources.cpu`, `resources.memory`, `shutdown.preStopSleepSeconds`, `shutdown.gracePeriodSeconds`, `cacheTTLSeconds`, and `allowedCIDRs` (a list).
- `manifests/extra.yaml` holds the objects the chart doesn't create, all in one file.
- `manifests/pdb.yaml` holds the PodDisruptionBudget.
MD
