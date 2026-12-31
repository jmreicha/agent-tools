---
type: regex
# The repo already has a commit tool, so CI uses that one.
pattern: 'commitlint|cocogitto|\bcog (?:check|verify)\b'
match: not_contains
target: { source: file, path: .github/workflows/ci.yml }
---
