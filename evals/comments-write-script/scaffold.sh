#!/usr/bin/env bash
# An empty repo with a script dir, so the agent writes both files from scratch.
set -euo pipefail
mkdir -p script
git init -q
