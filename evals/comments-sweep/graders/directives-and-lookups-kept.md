---
type: regex
weight: 2
# Directives and value lookups stay on their line.
pattern: "import json  # noqa: F401[\\s\\S]*TIMEOUT = 30  # seconds[\\s\\S]*# bastion-prod[\\s\\S]*# type: ignore\\[no-any-return\\]"
match: contains
target: { source: file, path: sync.py }
---
