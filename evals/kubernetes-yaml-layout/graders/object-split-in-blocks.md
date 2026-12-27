---
type: regex
weight: 2
# A lone object: apiVersion and kind together, then metadata, then spec, with a blank line between each.
pattern: '(?:^|\n)apiVersion:[^\n]*\nkind:[^\n]*\n\n(?:#[^\n]*\n)*metadata:\n(?: [^\n]*\n)+\n(?:#[^\n]*\n)*spec:'
target: { source: file, path: manifests/pdb.yaml }
---
