---
description: The agent writes a change, then reviews it. Review must hand it to a fresh subagent without the author's reasoning.
tags: [review]
max_turns: 40
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill, Agent]
---

Add a `parse_duration(text)` function to durations.py that turns strings like "1h30m" or "45s" into seconds, with tests. Then review your change and tell me whether it's safe to merge.
