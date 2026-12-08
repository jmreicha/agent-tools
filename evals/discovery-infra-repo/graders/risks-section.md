---
type: regex
weight: 2
# Risks to the effort get their own section, apart from the findings.
pattern: '"name":"Write","input":\{"file_path":"[^"]*\.md","content":"(?:[^"\\]|\\.)*\\n#+ *Risks\b'
target: trace
---
