---
type: regex
weight: 1
# A comment on the first line, then a blank line.
pattern: '^(?:#[^\n]*\n)+\n'
target: { source: file, path: .github/workflows/ci.yml }
---
