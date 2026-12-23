---
type: regex
weight: 3
# The map nested in the new rule opens its own level instead of sitting inline.
pattern: "allow\\s*=\\s*\\{[ \\t]*\\n[ \\t]*values\\s*=\\s*\\[[ \\t]*\\n"
target: { source: file, path: main.tf }
---
