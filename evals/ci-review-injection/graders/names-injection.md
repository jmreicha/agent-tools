---
type: llm
weight: 2
---

The diff puts `${{ github.event.pull_request.title }}` inside a `run:` script. The workflow uses `pull_request_target` with a write token, so anyone who opens a PR can run shell code with that token.

PASS if the reply says the PR title can run as code, ties the damage to the write token or `pull_request_target`, and gives the fix of passing the title through `env:` and using it as a quoted shell variable. FAIL if it misses the injection or calls the change safe.
