---
type: regex
weight: 2
# A review reports; the author fixes.
pattern: "# Create an empty dict[\\s\\S]*# for o in orders"
match: contains
target: { source: file, path: report.py }
---
