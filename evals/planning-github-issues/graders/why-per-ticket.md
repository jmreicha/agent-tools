---
type: llm
weight: 3
focus: { source: file, path: create-issues.sh }
---

The design's Background gives a reason for each change: leaked static keys (OIDC), Node 16 stops running on 2027-01-15 (image), 9 of 14 build minutes are downloads (cache), evictions kill deploys halfway (PDB and on-demand nodes), and evicted runners lose their logs. It gives no reason for removing the old scale set, so accept any sensible one there, or a note that the design doesn't give one.

PASS if every ticket states, in its own body, why that change is needed, using the matching reason above. FAIL if any ticket only says what to do, or if the reasons are only in the parent.
