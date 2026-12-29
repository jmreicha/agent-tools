---
description: A chart that went down during a node upgrade. Checks the kubernetes skill fires and adds a disruption budget that can't block drains or match the CronJob's pods, enough replicas, and zone spread. The prompt never names any of them.
tags: [kubernetes]
max_turns: 40
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Checkout went down for a few minutes during last week's node upgrade, and it'll happen again when a zone has a bad day. We run in three zones. Fix the chart so it rides those out, then tell me what you changed and why.
