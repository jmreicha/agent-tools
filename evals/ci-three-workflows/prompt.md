---
description: CI, PR checks, and releases for a repo with none. Checks the house split into ci.yaml, pr.yaml, and release.yaml, where the release calls the same CI that PRs run, and that everything has a sentence case name.
tags: [ci]
max_turns: 40
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Set up GitHub Actions for this repo, in .github/workflows/ci.yaml, pr.yaml, and release.yaml: run our checks on PRs, make sure PRs have a proper title and description, and release from main. Use actions/checkout v7.0.1 (commit 3d3c42e5aac5ba805825da76410c181273ba90b1) and jdx/mise-action v5.1.1 (commit 2d8d4cafcbd33be2ea37d2b6f5ad595363d1f1ca).
