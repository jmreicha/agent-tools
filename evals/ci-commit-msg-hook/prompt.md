---
description: A repo whose commitizen hook runs only at commit-msg, with a CI job that runs every hook with --all-files. Checks that CI gains its own check of the PR's commit range, with the history to do it. The prompt never names the hook or the stage.
tags: [ci, conventions]
max_turns: 40
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Some people on the team never install the git hooks. Make sure CI enforces everything our pre-commit config does, so nothing gets through that way.
