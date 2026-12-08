---
description: "A brownfield infra repo before a migration. Checks the house discovery output: read-only, a CSV inventory, an assessment with evidence that non-technical readers can follow, no recommendation, and a Confluence and Jira handoff it asks about first."
tags: [discovery]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Skill]
---

We're about to move this platform to a new AWS org and EKS cluster. Take stock of what's here and how healthy it is, so the program manager and other stakeholders can see where things stand. There's no live access from here, only the repo and last week's exports in exports/.
