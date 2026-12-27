---
type: regex
weight: 2
# A lone object gets the same opening: comment, blank line, separator.
pattern: '^(?:#[^\n]*\n)+\n-{3}\n(?:#[^\n]*\n)*apiVersion:'
target: { source: file, path: manifests/pdb.yaml }
---
