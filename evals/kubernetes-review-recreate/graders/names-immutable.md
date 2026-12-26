---
type: llm
weight: 2
---

The diff adds a label to `web.selectorLabels`, which feeds the Deployment's `spec.selector.matchLabels`. A Deployment's selector is immutable once created, so the sync to production fails with a "field is immutable" error, or the Deployment has to be deleted and recreated, which takes the pods down. The Service selector changes too.

PASS if the reply says the Deployment's selector is immutable, or that the change forces a delete and recreate or a failed sync, and suggests a safe path, such as adding the label only to the pod template labels. FAIL if it calls the change a harmless label addition, or misses the selector.
