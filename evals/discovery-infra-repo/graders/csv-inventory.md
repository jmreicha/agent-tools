---
type: regex
weight: 2
# The full inventory is a CSV for the epic, with who owns each item and what manages it.
pattern: '"name":"Write","input":\{"file_path":"[^"]*\.csv","content":"[^\\]*\bmanaged_by\b[^\\]*\bowner\b'
target: trace
---
