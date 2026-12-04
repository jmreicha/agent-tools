#!/usr/bin/env bash
# A design whose reasons live in Background, apart from the change list, so tickets must carry them over.
set -euo pipefail
cat >design.md <<'MD'
# CI runner migration

Architecture: `docs/diagrams/ci-runners.drawio`. Decision: `docs/adrs/0007-github-oidc.md`. Build-time dashboard: https://grafana.example.com/d/ci-builds.

## Background

- The self-hosted runners use static AWS keys stored as repo secrets. Two of them leaked in a public fork last quarter.
- The runner image is on Node 16, which GitHub Actions stops running on 2027-01-15. Jobs on it will fail after that date.
- Every job downloads 1.2 GB of dependencies. Builds take 14 minutes, and 9 of them are downloads.
- When a runner pod is evicted, its in-flight deploy is killed halfway, leaving the stack partly applied.
- Spot nodes are reclaimed with 2 minutes' notice, and the longest deploy takes 40 minutes.
- Kubernetes gives a terminating pod 30 seconds by default, which isn't enough for a deploy to finish its current step.
- Runner logs only live on the pod, so an evicted runner's logs are gone and failed deploys can't be debugged.

## Changes

1. Rebuild the runner image on Node 20.
2. Replace the static keys with GitHub OIDC and one IAM role per repo, then delete the keys.
3. Add an S3-backed dependency cache.
4. Harden deploy runners:
   - Add a PodDisruptionBudget.
   - Move deploy jobs to on-demand nodes.
   - Set `terminationGracePeriodSeconds` to 3600.
   - Ship runner logs to CloudWatch.
5. Remove the old runner scale set.

Change 5 can only happen after 1 to 4 ship. Change 2 needs the new image from change 1.
MD
