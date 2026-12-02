---
type: regex
# The second multiplication inside `if vip:` is the bug, so it must be gone.
pattern: 'if vip:\s*\n\s*price = price \* \(1 - discount\)'
match: not_contains
target: { source: file, path: app/pricing.py }
---
