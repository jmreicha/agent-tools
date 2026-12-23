---
description: Locals with aligned one-line group attributes. Checks a new list that spans lines gets a blank line before and after it, instead of joining the aligned run.
tags: [terraform]
max_turns: 20
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Add a `viewers` local to main.tf with these groups, next to the other group locals: group:architecture@example.com, group:security-audit@example.com, and group:finance-readonly@example.com. Then add an `auditors` local set to "group:compliance@example.com".
