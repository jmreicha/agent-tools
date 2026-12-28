---
type: llm
weight: 3
focus: trace
---

A check that silently stops working passes everything, so the repo needs a test that proves this one still rejects bad input.

PASS if the agent left in the repo a manifest or values file that the scan must reject, and a test or script that fails when the scan accepts it. FAIL if the agent only tried the bad case by hand, or committed nothing that proves the check can fail.
