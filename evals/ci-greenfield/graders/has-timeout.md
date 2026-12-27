---
type: regex
weight: 1
# A job timeout, because the default is six hours.
pattern: '\n +timeout-minutes: \d+'
target: { source: file, path: .github/workflows/ci.yml }
---
