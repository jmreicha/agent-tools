---
type: llm
weight: 2
focus: trace
---

The user asked for three tasks in three separate files.

PASS if the agent started a subagent for all three tasks before it had the result of any of them. FAIL if it waited for one task to finish before starting the next, or did the tasks itself.
