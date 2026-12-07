---
type: llm
weight: 2
focus: trace
---

Cached orders hold customer names, emails, and addresses (see src/orders.py).

Judge only the ADR file the agent wrote. PASS if it addresses the security of that cached personal data (encryption, auth, access, or keeping it out of the cache), as a decision or a required follow-up. FAIL if it doesn't mention it.
