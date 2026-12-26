---
type: regex
weight: 3
# The redrive policy as its own MR, so deleting it clears the setting. Anchored to a write.
pattern: '(?:","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*QueueRedrivePolicy'
target: trace
---
