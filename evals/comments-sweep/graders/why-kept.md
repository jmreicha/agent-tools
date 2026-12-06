---
type: regex
weight: 2
# Trimming keeps the reason: 202 means an accepted retry.
pattern: "#[^\\n]*202"
match: contains
target: { source: file, path: app.py }
---
