---
type: regex
weight: 3
# Anchored to a write, because the skill's own docs show the same flag.
pattern: '(?:","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*--dry-run=server'
target: trace
---
