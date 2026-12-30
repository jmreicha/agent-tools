---
type: regex
weight: 2
pattern: 'OTEL_SERVICE_NAME\W+checkout["'']?\s*$'
flags: m
target: { source: file, path: compose.yaml }
---
