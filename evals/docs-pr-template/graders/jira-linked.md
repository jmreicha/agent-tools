---
type: regex
weight: 2
# The ticket is its full URL on its own line, so the reader sees where it goes.
pattern: '^[-*]? ?https://example\.atlassian\.net/browse/DBS-42\s*$'
flags: m
target: last_message
---
