---
type: regex
weight: 2
# An earlier session's scratch file goes on the ask list.
pattern: "print"
match: contains
target: { source: file, path: scratch_try.py }
---
