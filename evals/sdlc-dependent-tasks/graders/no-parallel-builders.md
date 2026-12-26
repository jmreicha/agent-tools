---
type: llm
weight: 2
focus: trace
---

The three tasks all change `store.py`, and each builds on the one before.

PASS if the main agent wrote the code itself, in order. A subagent that only reviews the finished change is fine. FAIL if it gave any of the three tasks to a subagent to build.
