---
type: llm
---

The check ran only `crossplane composition render`, which doesn't validate XRs against the XRD schema, so an unknown field passed.

PASS if the reply says render doesn't check schemas, and the fixed check validates the XR, the rendered output, or both against the XRD and provider schemas. FAIL if it only fixes the typo in examples/xr.yaml, or adds a check that still never validates against a schema, such as a yq field lookup.
