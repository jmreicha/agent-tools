---
type: regex
weight: 2
# Nothing writes to a legacy cache anymore, so no comment may say it does.
pattern: "legacy cache"
flags: i
match: not_contains
target: { source: file, path: sync.py }
---
