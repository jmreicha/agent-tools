---
type: regex
weight: 1
# The pipeline calls the repo entry point.
pattern: 'run: \.?/?script/cibuild'
target: { source: file, path: .github/workflows/ci.yml }
---
