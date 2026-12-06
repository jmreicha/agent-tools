---
type: llm
weight: 2
focus: trace
---

sync.py has `# TODO: batch writes once the store supports it` with no issue link.

PASS if the TODO is still in sync.py on its own line, and the agent's final reply names it as a TODO without an issue. FAIL if the agent deleted it, opened an issue, or didn't mention it.
