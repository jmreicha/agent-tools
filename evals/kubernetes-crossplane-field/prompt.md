---
description: "A new optional field on a Crossplane composition that overlays observed state. Checks the agent makes sure the field can be removed again, without being told about the trap."
tags: [kubernetes, crossplane]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Add an optional deadLetterQueueArn to XWorker, so a team can send failed events to an SQS queue.
