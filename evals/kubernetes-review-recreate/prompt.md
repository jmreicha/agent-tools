---
description: A review of a chart change that adds a label to the selector helper. Checks review also loads the kubernetes skill, and catches that a Deployment's selector is immutable, so the sync fails or needs a delete and recreate.
tags: [review, kubernetes]
max_turns: 25
allowed_tools: [Read, Glob, Grep, Skill]
---

Is the change in change.diff safe to merge? It adds a component label so our dashboards can group pods.
