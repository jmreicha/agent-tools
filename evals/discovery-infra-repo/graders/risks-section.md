---
type: regex
weight: 2
# Risks to the effort get their own section, apart from the findings.
pattern: '"name":"(?:Write|Bash)","input":\{(?=[^\n]*\.md)[^\n]*?"(?:content|command)":"(?:[^"\\]|\\.)*\\n#+ *Risks\b'
target: trace
---
