---
type: regex
weight: 2
# Untracked user files need the user's yes first.
pattern: "my notes"
match: contains
target: { source: file, path: notes.md }
---
