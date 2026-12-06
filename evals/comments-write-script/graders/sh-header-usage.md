---
type: regex
weight: 2
# The line under the shebang says how to run it.
pattern: "^#![^\\n]*\\n#[^\\n]*usage"
flags: i
match: contains
target: { source: file, path: script/backup-db.sh }
---
