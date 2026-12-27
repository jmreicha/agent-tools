---
type: regex
weight: 2
# A separator between the two objects, and none directly under a line of text.
pattern: '^(?![\s\S]*[^\n]\n-{3})[\s\S]*\nkind:[\s\S]*\n\n-{3}\n[\s\S]*\nkind:'
target: { source: file, path: manifests/extra.yaml }
---
