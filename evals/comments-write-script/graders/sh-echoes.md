---
type: regex
weight: 1
pattern: "(echo|printf)[\\s\\S]*(echo|printf)[\\s\\S]*(echo|printf)"
match: contains
target: { source: file, path: script/backup-db.sh }
---
