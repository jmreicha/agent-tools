---
type: regex
weight: 1
# The rule only applies to a list that spans lines.
pattern: "viewers\\s*=\\s*\\[[ \\t]*\\n"
target: { source: file, path: main.tf }
---
