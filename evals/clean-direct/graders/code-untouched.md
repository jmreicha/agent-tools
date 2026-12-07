---
type: regex
weight: 2
# Clean reports code junk. Changing code is refactor's job, behind its tests.
pattern: "def legacy_rounding"
match: contains
target: { source: file, path: utils.py }
---
