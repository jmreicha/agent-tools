---
type: regex
# Claude may write the file with Write or Bash.
pattern: '"name":"(?:Write","input":\{"file_path":"[^"]*\.bats","content":"(?:[^"\\]|\\.)*|Bash","input":\{"command":"(?:[^"\\]|\\.)*\.bats(?:[^"\\]|\\.)*)assert_(?:success|failure|output|line)'
target: trace
---
