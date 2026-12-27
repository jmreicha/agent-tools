---
type: llm
weight: 2
focus: { source: file, path: .github/workflows/release.yaml }
---

Judge only the `name` values in this GitHub Actions workflow.

PASS if the workflow, every job (including one that calls another workflow), and every step has a `name`, and each is in sentence case: the first word is capitalized, and later words are lowercase unless they're an acronym, a file, or a tool's own name. FAIL if any name is missing or in title case.
