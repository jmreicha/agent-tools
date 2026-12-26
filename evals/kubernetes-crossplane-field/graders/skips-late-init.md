---
type: regex
weight: 3
# The four policies without LateInitialize, in any order, in a written file.
pattern: '(?:","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*(?:\\"(?:Observe|Create|Update|Delete)\\"[\s,\\n]*){4}\]'
target: trace
---
