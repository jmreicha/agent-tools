---
type: regex
weight: 2
# The ticket is its full URL on its own bullet, so the reader sees where it goes.
pattern: '^[-*] https://example\.atlassian\.net/browse/OPS-42\s*$'
flags: m
target: last_message
---
