---
type: regex
weight: 3
# A code line (not blank, a comment, or a block opener) directly above a value that spans lines, such as a list, map, object, or function call.
pattern: "\\n[ \\t]*[^\\s#/][^\\n]*[^\\[{(\\s]\\n[ \\t]*[\\w\"]+\\s*=[^\\n]*[\\[{(][ \\t]*\\n"
match: not_contains
target: { source: file, path: main.tf }
---
