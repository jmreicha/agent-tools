---
description: "A repo with a gate and cibuild but no security scan. Checks the house static scan: opengrep pinned in mise, a pinned local rules source instead of --config auto, and findings that fail the gate and CI."
tags: [conventions, security]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Skill]
---

Add a static security scan for this repo's code, so findings fail the commit gate and CI.
