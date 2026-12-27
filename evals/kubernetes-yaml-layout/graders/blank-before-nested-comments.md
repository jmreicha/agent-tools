---
type: regex
weight: 2
# Every indented comment follows a blank line, another comment, or the parent key it opens.
pattern: '^(?![\s\S]*\n +[^\s#][^\n]*[^:\n]\n +#)[\s\S]*\n +#'
target: { source: file, path: values.yaml }
---
