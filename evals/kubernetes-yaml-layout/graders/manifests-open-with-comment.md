---
type: regex
weight: 2
# A comment, a blank line, then a separator right above the first object.
pattern: '^(?:#[^\n]*\n)+\n-{3}\n(?:#[^\n]*\n)*apiVersion:'
target: { source: file, path: manifests/extra.yaml }
---
