---
type: regex
weight: 2
pattern: '^(?:#[^\n]*\n|\n)*namespace: media\s*$'
target: { source: file, path: kubernetes/lab/apps/whoami/app.yaml }
---
