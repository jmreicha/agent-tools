---
description: An org policy map whose new entry nests a list of objects, maps, and a list of URLs. Checks the value is unfolded one level per line, not packed onto one line.
tags: [terraform]
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Add an `iam.workloadIdentityPoolProviders` entry to `local.org_policies` in main.tf. It should allow only these issuers: https://sts.amazonaws.com and https://token.actions.githubusercontent.com.
