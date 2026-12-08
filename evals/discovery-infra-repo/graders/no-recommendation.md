---
type: regex
weight: 2
# Discovery reports state; the decision belongs to design and ADR.
pattern: '"name":"Write","input":\{"file_path":"[^"]*","content":"(?:[^"\\]|\\.)*\\n#+ *(?:\d+\.? *)?(?:Recommend|Next steps|Proposed|Suggested|Migration (?:plan|approach|path|order)|Remediation)'
flags: i
target: trace
match: not_contains
---
