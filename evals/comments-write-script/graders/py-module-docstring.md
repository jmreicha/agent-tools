---
type: regex
weight: 2
# A Python script's header is its module docstring. A uv dependency block may come first.
pattern: "^(#![^\\n]*\\n)?\\s*(# /// script\\n(#[^\\n]*\\n)*)?\\s*(\"\"\"|''')"
match: contains
target: { source: file, path: script/prune_backups.py }
---
