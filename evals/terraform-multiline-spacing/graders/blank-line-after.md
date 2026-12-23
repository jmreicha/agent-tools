---
type: regex
weight: 3
# An attribute directly below the closing bracket of a value that spans lines.
pattern: "\\n[ \\t]*[\\]})]+[ \\t]*\\n[ \\t]*[\\w\"]+\\s*="
match: not_contains
target: { source: file, path: main.tf }
---
