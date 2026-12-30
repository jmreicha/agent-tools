---
type: regex
weight: 2
pattern: 'deployment\.environment\.name=production'
target: { source: file, path: compose.yaml }
---
