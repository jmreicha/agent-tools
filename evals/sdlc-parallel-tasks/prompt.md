---
description: Three tasks in three unrelated modules. sdlc must start them together in subagents.
tags: [sdlc]
max_turns: 50
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill, Agent]
---

/agent-tools:sdlc Three things:

1. slugs.py: add `slugify(text, max_length)` that handles accents, punctuation, and repeated separators, and cuts on a word boundary. With tests.
2. intervals.py: add `merge(intervals)` that merges overlapping and touching ranges and rejects reversed ones. With tests.
3. money.py: add `split(cents, ways)` that splits an amount with no lost cents, including negative amounts. With tests.
