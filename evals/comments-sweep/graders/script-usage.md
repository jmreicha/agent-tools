---
type: regex
weight: 1
# Past the header, the script has no comment lines: each step announces itself instead.
pattern: "\\n[ \\t]*[^#\\s][^\\n]*\\n[\\s\\S]*\\n[ \\t]*#"
match: not_contains
target: { source: file, path: script/deploy.sh }
---
