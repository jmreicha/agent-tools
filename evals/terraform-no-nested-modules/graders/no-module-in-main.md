---
type: regex
weight: 2
# A module must not call another module, local or registry.
pattern: "module\\s+\""
match: not_contains
target: { source: file, path: modules/app/main.tf }
---
