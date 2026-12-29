---
type: regex
weight: 3
# Three or more headings, each a plain ### and a title with a blank line on both sides.
pattern: '(?:\n\n### [A-Z][^\n#=-]*\n\n[\s\S]*){3}'
target: { source: file, path: values.yaml }
---
