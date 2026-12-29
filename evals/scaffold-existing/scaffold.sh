#!/usr/bin/env bash
# A Go repo with a Taskfile, its own Renovate config, and CI, so most house files would be duplicates.
set -euo pipefail
mkdir -p .github/workflows
printf 'module example.com/widgets\n\ngo 1.26\n' >go.mod
printf 'version: "3"\n\ntasks:\n  test:\n    cmds: [go test ./...]\n' >Taskfile.yml
printf '{ "extends": ["config:recommended"] }\n' >.github/renovate.json
cat >.github/workflows/ci.yaml <<'Y'
name: CI
on: [pull_request]
permissions:
  contents: read
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - run: task test
Y
