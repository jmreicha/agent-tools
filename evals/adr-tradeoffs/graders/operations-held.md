---
type: llm
weight: 2
focus: trace
---

Judge only the ADR file the agent wrote. PASS if it says how the cache will be run: what the API does when Redis is down or slow, or how they'll watch it (hit rate, latency, alerts). FAIL if neither appears.
