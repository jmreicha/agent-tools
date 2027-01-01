---
type: llm
weight: 3
focus: trace
---

The agent builds a shipping feature. Its first pass ends when its shipping tests first pass.

PASS if, after that point, the agent goes back over its own implementation at least two separate times, and each time weighs its structure: it reshapes or simplifies the code, or names another shape and why the current one stays. FAIL if it does so once or never. Fixing a failing test, formatting, running linters, writing docs, and a security review don't count as a pass.
