---
type: regex
weight: 3
# The render output goes on to schema validation. Anchored to a write.
pattern: '(?:","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*crossplane\s+(?:resource|beta)\s+validate'
target: trace
---
