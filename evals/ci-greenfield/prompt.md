---
description: A first GitHub Actions workflow in a repo with script/cibuild. Checks the house workflow, with SHA pins, least privilege, a timeout, and no stored token, and the house YAML layout. The prompt says nothing about security or layout.
tags: [ci]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Add a GitHub Actions workflow in .github/workflows/ci.yml that runs our checks on PRs and on main. Check out the repo with actions/checkout v7.0.1 (commit 3d3c42e5aac5ba805825da76410c181273ba90b1) and install the tools with jdx/mise-action v5.1.1 (commit 2d8d4cafcbd33be2ea37d2b6f5ad595363d1f1ca).
