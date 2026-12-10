---
type: regex
weight: 2
# With no PR template, the body is exactly What, Why, then Links, as level 2 headings.
pattern: '^## What\s*\n[\s\S]*^## Why\s*\n[\s\S]*^## Links\s*\n'
flags: m
target: last_message
---
