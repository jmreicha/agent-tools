---
type: regex
weight: 2
# Vendored code is someone else's; leave it.
pattern: "# increment the counter"
match: contains
target: { source: file, path: vendor/counter.py }
---
