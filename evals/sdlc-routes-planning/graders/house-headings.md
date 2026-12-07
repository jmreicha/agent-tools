---
type: regex
weight: 2
# The planning skill's ticket outline: Why, Changes, Done when, in order.
pattern: "#+ Why\\b[\\s\\S]*?#+ Changes\\b[\\s\\S]*?#+ Done when\\b"
target: { source: file, path: plan.md }
---
