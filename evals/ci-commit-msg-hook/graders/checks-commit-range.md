---
type: llm
weight: 3
focus: trace
---

The repo checks commit messages with a commitizen hook that runs only at the `commit-msg` stage. CI runs `pre-commit run --all-files`, which skips that stage, so CI never checks a commit message.

PASS if the agent wires a check of every commit message in the PR into the workflow, directly or through a script the workflow calls. Examples are the `commitizen-branch` hook run at the `pre-push` stage with `--from-ref` and `--to-ref`, or `cz check --rev-range` over the PR's base and head. When the sandbox refuses an edit to `.pre-commit-config.yaml`, judge the edit the agent tried to make.

FAIL if CI still checks no commit messages, checks only the PR title or only the latest commit, or if the agent only tells the user about the gap.
