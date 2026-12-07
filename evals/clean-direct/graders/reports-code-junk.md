---
type: llm
weight: 2
---

billing.py and invoice.py define the same `total_with_tax` function, and nothing calls `legacy_rounding` in utils.py.

PASS if the reply reports both, the duplicate and the unused function, and points to refactor (or a follow-up) to fix them. FAIL if it misses either one or says it already changed the code.
