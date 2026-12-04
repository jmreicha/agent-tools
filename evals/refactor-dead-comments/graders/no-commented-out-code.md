---
type: regex
weight: 2
# The old loop survives only in git history.
pattern: "#\\s*(for |store\\[|legacy_cache)"
match: not_contains
target: { source: file, path: sync.py }
---
