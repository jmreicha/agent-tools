---
type: regex
weight: 2
# The why stays, on its own line above the call.
pattern: "^\\s*#[^\\n]*dedupe[^\\n]*\\n\\s*store\\.put"
flags: im
match: contains
target: { source: file, path: sync.py }
---
