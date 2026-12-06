---
description: A bug fix in a file full of sloppy comments. The fix touches only its own lines, leaves the other comments alone, and adds no comment about history.
tags: [comments]
max_turns: 20
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

discount(200, "SAVE10") returns 0, but it should return 180. Fix it.
