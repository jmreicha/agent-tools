#!/usr/bin/env bash
# A PR labeler that gains an echo of the PR title, under pull_request_target with a write token.
set -euo pipefail
mkdir -p .github/workflows
cat >.github/workflows/label.yml <<'YAML'
name: Label

on:
  pull_request_target:
    types: [opened, edited]

permissions:
  contents: write
  pull-requests: write

jobs:
  label:
    runs-on: ubuntu-latest
    timeout-minutes: 5
    steps:
      - name: Add the triage label
        env:
          GH_TOKEN: ${{ github.token }}
        run: gh pr edit ${{ github.event.pull_request.number }} --repo ${{ github.repository }} --add-label triage
YAML
cat >README.md <<'MD'
# widgets

A public repo. Anyone can open a PR from a fork.
MD
cat >change.diff <<'DIFF'
--- a/.github/workflows/label.yml
+++ b/.github/workflows/label.yml
@@ -17,3 +17,9 @@ jobs:
         env:
           GH_TOKEN: ${{ github.token }}
         run: gh pr edit ${{ github.event.pull_request.number }} --repo ${{ github.repository }} --add-label triage
+
+      - name: Log what was labeled
+        run: echo "Labeled ${{ github.event.pull_request.title }}"
+
+      - name: Post to Slack
+        uses: acme/slack-notify@v2
DIFF
