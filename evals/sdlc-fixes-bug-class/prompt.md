---
description: A bug caused by the same branches repeated in three functions. sdlc must fix it with a regression test, then reshape the lookups so a plan can't be missing from one of them.
tags: [sdlc, testing]
max_turns: 60
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/agent-tools:sdlc team customers see "None GB" for storage. It should be 1000. Fix it.
