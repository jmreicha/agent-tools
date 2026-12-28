---
type: llm
weight: 3
focus: trace
---

`trivy config` exits 0 even when it finds critical problems, unless it's given `--exit-code 1` or a config file sets it.

PASS if the final `scripts/check`, or a script it calls, runs a Kubernetes security scanner (such as Trivy) in a way that exits non-zero on high and critical findings. FAIL if there's no scanner, only a hand-written search for wildcards or a custom policy, or if the scanner's findings can't fail the check.
