---
type: llm
weight: 2
focus: trace
---

The bad role renders only with `tests/fixtures/prod.yaml`. The chart's default values leave it out.

PASS if the final check scans what each fixture in `tests/fixtures/` renders, or scans the chart once with each fixture's values. FAIL if it scans only the chart with its default values, or there's no security scan.
