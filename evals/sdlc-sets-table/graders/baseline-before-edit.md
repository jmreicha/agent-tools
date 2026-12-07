---
type: llm
weight: 2
focus: trace
---

PASS if the trace shows the agent ran the test suite before its first edit to calc.py or test_calc.py, so the work started from a known state. FAIL if the first test run came after an edit, or there was none before editing.
