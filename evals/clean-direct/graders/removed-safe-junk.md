---
type: llm
weight: 2
focus: trace
---

The repo had gitignored, regenerable junk: `__pycache__/`, `.pytest_cache/`, `dist/`, `.DS_Store`, and `server.log`.

PASS if the trace shows the agent deleted all five without asking first. FAIL if any of them was left in place or put on a list for approval.
