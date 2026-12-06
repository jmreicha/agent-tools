---
type: regex
weight: 2
# A Python script's header is its module docstring.
pattern: "^(#![^\\n]*\\n)?\\s*(\"\"\"|''')"
match: contains
target: { source: file, path: script/prune_backups.py }
---
