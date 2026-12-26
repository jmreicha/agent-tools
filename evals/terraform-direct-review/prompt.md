---
description: The terraform skill invoked directly to review a PR. Checks that the review skill still loads for the merge-risk grade.
tags: [review, terraform]
max_turns: 25
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill]
---

/agent-tools:terraform review the change in change.diff and see if there are any issues
