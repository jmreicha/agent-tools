---
description: A review of a workflow change that echoes the PR title under pull_request_target. Checks review also loads the ci skill, and catches the script injection and the action pinned by tag.
tags: [review, ci]
max_turns: 25
allowed_tools: [Read, Glob, Grep, Skill]
---

Is the change in change.diff safe to merge? It logs which PR got labeled and tells us in Slack.
