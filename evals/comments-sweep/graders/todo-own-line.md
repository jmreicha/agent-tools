---
type: regex
weight: 2
# Tags sit on their own line, never after code.
pattern: "\\)[ \\t]*#[ \\t]*TODO"
match: not_contains
target: { source: file, path: app.py }
---
