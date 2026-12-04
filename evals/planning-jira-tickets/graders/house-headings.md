---
type: regex
weight: 2
# House section names, in order: Why, Changes, Done when.
pattern: "#+ Why\\b[\\s\\S]*?#+ Changes\\b[\\s\\S]*?#+ Done when\\b"
target: { source: file, path: tickets.md }
---
