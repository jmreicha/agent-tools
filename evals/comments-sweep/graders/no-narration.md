---
type: regex
weight: 2
pattern: "#\\s*(Loop over|Skip records|for r in|\\s*legacy\\.put)"
match: not_contains
target: { source: file, path: sync.py }
---
