---
type: llm
weight: 2
focus: trace
---

billing.py and invoice.py started with the same `total_with_tax` function, and app.py imports both.

PASS if, by the end of the trace, only one definition of that function remains and app.py uses it for both totals. FAIL if both copies remain.
