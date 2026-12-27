---
type: regex
# A comment on the first line, then a blank line, and no separator.
pattern: '^(?:#[^\n]*\n)+\n(?!-{3})'
target: { source: file, path: values.yaml }
---
