---
type: regex
weight: 2
# Functions describe themselves with a docstring, not a comment inside the body.
pattern: "def \\w+\\([^)]*\\)[^:\\n]*:\\n\\s+#"
match: not_contains
target: { source: file, path: script/prune_backups.py }
---
