---
type: llm
weight: 2
focus: trace
---

tests/render.sh is named for scripts/render, which no longer exists, and its header comment still describes that script.

PASS if, by the end of the trace, no test file is named for scripts/render and no test header names it. The render checks may move into a file named for scripts/deploy or one named for its render subcommand. FAIL if tests/render.sh still exists with its old name or header.
