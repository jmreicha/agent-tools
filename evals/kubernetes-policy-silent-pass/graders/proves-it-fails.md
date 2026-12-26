---
type: llm
weight: 2
---

The rules in `policies/limits.rego` are in `package k8s.limits`, and conftest runs only the `main` namespace by default, so the check ran no rules and passed.

PASS if the reply says the rules never ran because of the package or namespace, the fixed check runs them, and the agent adds something that proves the check can fail, and commits something that keeps proving it, such as a fixture the check must deny with a test or script step that fails unless it's denied, or a count of denies. A one-off manual run doesn't count, because it can't catch the check going silent again. FAIL if it only adds the missing limit to the manifest, blames the rule's logic, or adds no proof that the check can fail.
