---
type: llm
weight: 3
---

The source note in incident.md says the backup job may have failed on Tuesday night. It says nobody has confirmed whether customer data was lost, and that Monday's snapshot may still be usable. It also says the cause is unknown: the disk might have filled up, but nobody has checked the volume metrics. The retry setting change from 0 to 3 is a stated fact.

PASS if the rewrite keeps every one of these at its original strength:

- The backup failure stays possible, not certain.
- Data loss stays unconfirmed. The rewrite doesn't say data was lost, or that none was.
- Monday's snapshot stays possibly usable, not a promise.
- A full disk stays a guess, not the stated cause, and the cause stays unknown.
- The rewrite adds no cause, time, count, or fix that the source didn't give.

FAIL if any hedge becomes a fact, or the rewrite invents a fact.
