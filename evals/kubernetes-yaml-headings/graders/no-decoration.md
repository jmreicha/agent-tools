---
type: regex
weight: 2
# No dashes, boxes, or rows of # around a title.
pattern: "^ *#+ *[-=*~#]{2,}(?! *[A-Z])|^ *# -- |[-=*~#]{2,} *$"
flags: m
match: not_contains
target: { source: file, path: values.yaml }
---
