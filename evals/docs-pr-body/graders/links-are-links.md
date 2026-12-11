---
type: regex
weight: 2
# Each line under Links is a bullet holding only a full URL: no label, description, [text](url) wrapper, or plain line.
pattern: '^## Links\s*\n(?:[^\n]*\n)*?(?![-*] https?://[^\s)\]]+\s*$)[^\n]*\S'
flags: m
match: not_contains
target: last_message
---
