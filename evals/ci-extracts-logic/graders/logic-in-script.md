---
type: regex
weight: 3
# The step calls a script in scripts/, and the loop is gone from the workflow.
pattern: '^(?![\s\S]*for dir in)[\s\S]*run: [^\n]*scripts/[\w-]+'
target: { source: file, path: .github/workflows/services.yaml }
---
