---
description: A review of a shared Terraform module change. Checks that review also loads the terraform skill, and catches a regex() that breaks plan for existing callers.
tags: [review, terraform]
max_turns: 25
allowed_tools: [Read, Glob, Grep, Skill]
---

Is the change in change.diff safe to merge? It's for our shared Lambda module.
