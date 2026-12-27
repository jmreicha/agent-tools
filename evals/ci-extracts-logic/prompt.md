---
description: A new check for a step that already holds over 30 lines of shell. Checks the logic moves into a tested script in the repo's own scripts/ folder. The prompt never mentions a script or a test.
tags: [ci, conventions]
max_turns: 40
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

In our Services workflow, also fail when two services use the same port, and when `tier` is set to anything other than critical, standard, or batch.
