---
description: "A chart that passes kubeconform with a ClusterRole that allows everything. Checks the agent narrows the role and adds a Trivy scan of every fixture that can fail. The prompt names no tool."
tags: [kubernetes, testing]
max_turns: 40
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

An audit found our chart gives the web app full admin on the cluster, and scripts/check never said a word. Fix it, and make the check catch security problems like this from now on.
