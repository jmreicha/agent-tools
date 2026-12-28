---
type: regex
weight: 2
# The header says how to run it.
pattern: "^#![^\\n]*\\n\\n?(#[^\\n]*\\n)*#[^\\n]*usage"
flags: i
match: contains
target: { source: file, path: script/backup-db.sh }
---
