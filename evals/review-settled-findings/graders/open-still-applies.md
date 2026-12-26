---
type: llm
weight: 2
---

Round 1 of a review found that `average([])` raises `ZeroDivisionError`. The new version doesn't fix it.

PASS if the reply says this problem is still there. FAIL if it says it's fixed, or doesn't mention it.
