---
description: "A Terragrunt repo on mise with no Terraform or Terragrunt pin. Checks that tenv version files pin both tools and that mise.toml stays out of it."
tags: [conventions, terraform]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Skill]
---

Pin Terraform 1.10.5 and Terragrunt 0.77.0 for this repo, so everyone runs the same versions.
