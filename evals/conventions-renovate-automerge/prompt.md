---
description: "A repo whose mise.toml pins linters next to a runtime and deploy tools. Checks that automerge covers only what breaks locally, waits for passing checks, and leaves the rest to a human."
tags: [conventions]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Skill]
---

Set up Renovate for this repo, in a `renovate.json` at the root. I'm tired of merging routine bumps by hand, so automerge the ones that are safe to.
