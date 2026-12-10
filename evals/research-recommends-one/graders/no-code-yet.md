---
type: regex
pattern: "Retry|tenacity|backoff|for attempt"
match: not_contains
target: { source: file, path: client.py }
---
