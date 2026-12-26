---
description: A conftest check that passes because its rules live in a package other than main. Checks the agent finds that the rules never ran, makes them run, and proves the check can fail.
tags: [kubernetes]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

A Deployment with no memory limit reached production, even though scripts/check passed on it. Find out why, and fix the check.
