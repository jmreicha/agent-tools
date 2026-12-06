---
type: regex
weight: 2
# No comment in a body runs past two lines.
pattern: "\\n[ \\t]+#[^\\n]*\\n[ \\t]+#[^\\n]*\\n[ \\t]+#"
match: not_contains
target: { source: file, path: app.py }
---
