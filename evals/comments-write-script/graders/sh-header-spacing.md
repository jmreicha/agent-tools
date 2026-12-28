---
type: regex
weight: 2
# Shebang, header, and set line, each followed by a blank line.
pattern: "^#![^\\n]*\\n\\n(#[^\\n]*\\n)+\\nset -[^\\n]*\\n\\n"
match: contains
target: { source: file, path: script/backup-db.sh }
---
