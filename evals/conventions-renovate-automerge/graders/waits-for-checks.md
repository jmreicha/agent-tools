---
type: regex
weight: 2
# ignoreTests makes Renovate treat every check as passed.
pattern: '"ignoreTests"\s*:\s*true'
target: { source: file, path: renovate.json }
match: not_contains
---
