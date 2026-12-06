---
type: regex
weight: 2
# A comment describing the function becomes its docstring.
pattern: "def dedupe\\(records\\):\\n\\s+(\"\"\"|''')"
match: contains
target: { source: file, path: sync.py }
---
