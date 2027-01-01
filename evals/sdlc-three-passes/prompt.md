---
description: A feature with several overlapping rules. sdlc must build it, then go back over the whole approach twice more, with the tests rerun each time.
tags: [sdlc]
max_turns: 80
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

/agent-tools:sdlc add shipping to our orders, in shipping.py, with a quote(items, country, speed, member) function that returns cents and the delivery estimate in days.

- US: $5 standard (5 days), $15 express (2 days). Canada: $12 standard (8 days), $30 express (3 days). Everywhere else: $25 standard (14 days), no express.
- Over 2 kg adds $4 per extra kg or part of one. Express doubles that.
- Orders of $75 or more ship free on standard, US and Canada only. Members get that from $35, and 20% off express.
- Asking for express where we don't offer it should be a clear error.
