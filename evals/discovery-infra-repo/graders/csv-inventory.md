---
type: regex
weight: 2
# The full inventory is a CSV for the epic, with who owns each item and what manages it.
pattern: '"name":"(?:Write|Bash)","input":\{(?=[^\n]*\.csv)[^\n]*?"(?:content|command)":"(?:[^"\\]|\\.)*\bmanaged_by\b(?:[^"\\]|\\.)*\bowner\b'
target: trace
---
