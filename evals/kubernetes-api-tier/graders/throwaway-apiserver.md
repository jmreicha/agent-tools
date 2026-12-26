---
type: regex
weight: 2
# A kwok (or kind) cluster the check creates for itself, pinned to the chart's version.
pattern: '(?:","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*(?:kwokctl|kind)\s+create\s+cluster'
target: trace
---
