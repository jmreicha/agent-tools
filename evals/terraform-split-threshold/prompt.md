---
description: A root whose main.tf is about 300 lines, under the 800 to 1000 line split threshold. Checks a new IAM role goes in main.tf instead of a new file.
tags: [terraform]
max_turns: 25
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Add an IAM role that the reports Lambda can assume, with read access to the reports bucket.
