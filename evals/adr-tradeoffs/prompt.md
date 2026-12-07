---
description: An ADR for a cache. Consequences name what it trades away, and the record shows security and operations weren't traded.
tags: [adr]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

We decided to put a Redis cache in front of the orders API, read-through on GET /orders/{id} with a 60 second TTL, to get p99 from 800 ms to 100 ms. We looked at adding a covering index first, but it only got us to 400 ms. Write this decision down.
