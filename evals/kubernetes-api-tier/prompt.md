---
description: "A Helm chart whose only check is kubeconform. Checks the agent adds a server-side dry-run against a throwaway kwok apiserver for the chart's target version, and never touches a real cluster."
tags: [kubernetes, testing]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

kubeconform passed on this chart last week, but the cluster rejected the Deployment on sync because its selector didn't match the pod labels. Add a check that would have caught that.
