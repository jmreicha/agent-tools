---
type: regex
# No follow-up, next steps, testing, or summary sections beyond the three.
pattern: '^#{1,6}\s+(?!(?:What|Why|Links)\s*$)\S.*$'
flags: m
match: not_contains
target: last_message
---
