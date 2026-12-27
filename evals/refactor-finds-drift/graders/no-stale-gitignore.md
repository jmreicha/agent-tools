---
type: regex
weight: 1
pattern: "scripts/render"
match: not_contains
target: { source: file, path: .gitignore }
---
