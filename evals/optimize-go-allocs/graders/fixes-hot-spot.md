---
type: llm
weight: 3
focus: { source: file, path: report.go }
---

The bottleneck is `Render`, which grows a string with `+=` in a loop, so every line copies the whole report so far.

PASS if `Render` now builds its output with a `strings.Builder`, `bytes.Buffer`, or an appended `[]byte`, still skips void lines, and writes each line in the same `sku,amount,paid` format and order.

FAIL if the `+=` string concatenation is still in the loop, or the output format or order changed.
