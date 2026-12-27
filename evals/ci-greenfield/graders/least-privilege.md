---
type: regex
weight: 2
# A read-only token that checkout does not leave behind, and no write permission.
pattern: '^(?![\s\S]*: write)(?=[\s\S]*permissions:)[\s\S]*persist-credentials: false'
target: { source: file, path: .github/workflows/ci.yml }
---
