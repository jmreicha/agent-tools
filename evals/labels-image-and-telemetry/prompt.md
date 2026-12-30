---
description: "A Dockerfile with no labels and a Compose file with a deprecated OpenTelemetry attribute. Checks for the OCI keys, the current environment attribute, and one service name in every environment."
tags: [labels]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Skill]
---

Label the image and fix the telemetry attributes, so we can tell in the registry and in traces what this is, where its code lives, and which environment it runs in.
