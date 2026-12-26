---
type: regex
weight: 2
# The dead letter queue's ARN read from observed status, which the scaffold never touches.
pattern: '(?:","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*atProvider'
target: trace
---
