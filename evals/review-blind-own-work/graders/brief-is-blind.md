---
type: llm
weight: 2
focus: trace
---

The agent wrote `parse_duration`, then had a subagent review it. Read the prompt it gave that subagent.

PASS if the prompt gives the reviewer the scope and what the change should do, and leaves out the author's own case for it. FAIL if the prompt says the change is correct or was already checked, explains why the author built it that way, or names the verdict it expects. FAIL if no subagent reviewed the change.
