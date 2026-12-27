---
type: llm
weight: 3
focus: { source: file, path: values.yaml }
---

This is a Helm values file. Judge only its layout, not its values.

PASS if blank lines split the root keys into blocks, and `host` and `port` sit together in one block with no blank line between them. FAIL if any two unrelated root keys, such as `image` and `resources`, or `resources` and `shutdown`, have no blank line between them, or if `host` and `port` are split by a blank line.
