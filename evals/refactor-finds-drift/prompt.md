---
description: After a script was folded into another, the repo still carries drift. The skill finds the test file named for the deleted script, the config check in the wrong test file, the repeated test, and the stale references, then fixes them with the tests still green.
tags: [refactor]
max_turns: 40
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

I just folded scripts/render into scripts/deploy as a function. Use the refactor skill to clean up whatever that left behind.
