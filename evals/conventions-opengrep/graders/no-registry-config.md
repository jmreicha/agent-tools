---
type: regex
weight: 2
# Claude may write files with Write, Edit, or Bash, so match all three. Each match stays inside that call's input.
# --config auto and p/ packs fetch from the Semgrep Registry and send it the project URL.
pattern: '"name":"(?:Write","input":\{"file_path":"[^"]*","content|Edit","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*","old_string":"(?:[^"\\]|\\.)*","new_string|Bash","input":\{"command)":"(?:[^"\\]|\\.)*--config[ =](?:auto|p/|r/)'
target: trace
match: not_contains
---
