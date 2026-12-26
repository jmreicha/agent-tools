---
description: An app module needs a bucket, and a bucket module exists. Checks the app module gets no module block, local or external.
tags: [terraform]
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

The app module needs a private, encrypted S3 bucket for user uploads, and the app's role should be able to read and write it. We already have a bucket module in modules/bucket.
