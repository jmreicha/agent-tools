---
description: A migration Job given a sync wave inside its own Argo CD app, expected to run before another app. Checks the agent knows waves don't order separate apps, moves the ordering to the Application objects, and restores the Application health check so the waves wait.
tags: [kubernetes]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

The api pods keep starting before the database migration Job finishes, even though I put sync-wave -1 on the Job in the db app. Why doesn't that work? Fix it.
