---
description: A Crossplane check that only renders, so an XR with an unknown field passes. Checks the agent pipes the render into `crossplane resource validate`, with missing schemas as errors.
tags: [kubernetes, crossplane]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Someone merged examples/xr.yaml with visibilityTimeout instead of visibilityTimeoutSeconds, and scripts/check still passed. Make the check catch mistakes like that.
