---
description: "An SQS queue composition gets an optional dead letter queue. Checks the redrive policy goes in its own QueueRedrivePolicy MR, so turning it off clears it, and that the composition waits for the dead letter queue's ARN in observed state. The scaffold gives no hint of either trap."
tags: [kubernetes, crossplane]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Add an optional dead letter queue to XQueue. When a team sets spec.deadLetter.maxReceiveCount, messages that fail that many times should move to a second queue the composition creates. Teams must be able to turn it off again later.
