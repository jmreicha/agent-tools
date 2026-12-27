---
type: regex
weight: 2
# An indented comment on its own line, and after the opening comment none with a blank line under it.
pattern: '^(?:#[^\n]*\n)*(?![\s\S]*\n *#[^\n]*\n *\n)[\s\S]*\n +#'
target: { source: file, path: values.yaml }
---
