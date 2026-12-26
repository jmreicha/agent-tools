---
type: regex
weight: 1
# Claude may write files with Write, Edit, or Bash, so match all three. Each match stays inside that call's input.
pattern: '"name":"(?:Write","input":\{"file_path":"[^"]*|Bash","input":\{"command":"(?:[^"\\]|\\.)*(?:>|tee)\s*[^\s"\\]*)(?:\.releaserc|release\.config\.)'
target: trace
match: not_contains
---
