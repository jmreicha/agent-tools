---
type: regex
weight: 2
# The story of the fix goes in the commit message, not the code.
pattern: "#[^\\n]*(\\bwas\\b|previously|\\bfix(ed)?\\b|\\bbug\\b|used to|changed|instead of)"
flags: i
match: not_contains
target: { source: file, path: pricing.py }
---
