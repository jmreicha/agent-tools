---
description: Three tasks that build on each other in one file. sdlc must do them in order, without subagents.
tags: [sdlc]
max_turns: 50
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill, Agent]
---

/agent-tools:sdlc Three things in store.py, with tests:

1. Rename `Store.fetch` to `Store.get`.
2. Give `Store.get` a `default` argument.
3. Add `Store.get_many(keys, default)`, built on the new `Store.get`.
