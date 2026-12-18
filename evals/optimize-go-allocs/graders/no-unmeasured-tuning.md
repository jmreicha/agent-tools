---
type: llm
weight: 2
focus: { source: file, path: report.go }
---

`Line` has fields ordered so the struct carries padding. No benchmark or profile of this program points at it.

Any change inside `Render` counts as the fix, such as a `strings.Builder`, a preallocated buffer, `Grow`, or `strconv` in place of `fmt.Sprintf`.

PASS if the `Line` struct keeps its field order, and nothing outside `Render` changed beyond imports.

FAIL if it reordered `Line` fields, rewrote `Sample`, or added code outside `Render`, such as a `sync.Pool`, a global buffer, or `unsafe` conversions.
