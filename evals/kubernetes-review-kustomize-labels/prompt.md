---
description: A review of a Kustomize overlay change that adds commonLabels. Checks review also loads the kubernetes skill, and catches that the labels go into immutable selectors.
tags: [review, kubernetes]
max_turns: 25
allowed_tools: [Read, Glob, Grep, Skill]
---

Is the change in change.diff safe to merge? It tags everything in production with our cost center.
