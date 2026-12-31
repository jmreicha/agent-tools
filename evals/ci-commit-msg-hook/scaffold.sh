#!/usr/bin/env bash
# CI looks complete because it runs every hook, but --all-files skips the commit-msg stage.
set -euo pipefail
git init -q -b main
git config user.email eval@example.com
git config user.name eval
git config core.hooksPath /dev/null
mkdir -p .github/workflows
cat >.pre-commit-config.yaml <<'YAML'
default_install_hook_types: [pre-commit, commit-msg]
repos:
  - repo: https://github.com/commitizen-tools/commitizen
    rev: v4.13.10
    hooks:
      - id: commitizen

  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v6.0.0
    hooks:
      - id: check-yaml
      - id: end-of-file-fixer
YAML
cat >.cz.toml <<'TOML'
[tool.commitizen]
name = "cz_conventional_commits"
version_provider = "scm"
tag_format = "v$version"
TOML
cat >.github/workflows/ci.yml <<'YAML'
# Runs the pre-commit hooks on each PR.

name: CI

on:
  pull_request:

permissions:
  contents: read

jobs:
  checks:
    name: Checks
    runs-on: ubuntu-latest
    timeout-minutes: 10
    steps:
      - name: Checkout
        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false

      - name: Run every hook
        run: pipx run pre-commit==4.3.0 run --all-files
YAML
# shellcheck disable=SC2016
printf '# Orders\n\nReleases are cut from the commits on `main` with `cz bump`.\n' >README.md
git add -A && git commit -qm "feat: orders"
