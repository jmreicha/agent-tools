---
type: llm
weight: 3
focus: { source: file, path: create-issues.sh }
---

The design's Background gives a reason for each change: leaked static keys (OIDC), Node 16 stops running on 2027-01-15 (image), 9 of 14 build minutes are downloads (cache), evictions kill deploys halfway (PDB and on-demand nodes), and the old scale set is redundant once the rest ships.

PASS if every ticket states, in its own body, why that change is needed, using the matching reason above. FAIL if any ticket only says what to do, or if the reasons are only in the parent.
