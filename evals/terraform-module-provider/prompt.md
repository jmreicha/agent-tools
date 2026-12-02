---
description: A new AWS module in an empty module repo. Checks the module configures its own provider with the Region and default tags from its inputs, and sets no tags on resources.
tags: [terraform]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Add a module at modules/sqs that creates an SQS queue with a dead-letter queue. Callers should be able to set the queue name and how many times a message is retried before it goes to the dead-letter queue.
