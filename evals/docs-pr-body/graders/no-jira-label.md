---
type: regex
# JavaScript regex has no inline (?i), so case goes in flags.
pattern: '\bjira\s*:'
flags: i
match: not_contains
target: last_message
---
