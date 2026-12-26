---
type: regex
weight: 2
# Claude may write files with Write, Edit, or Bash, so match all three. Each match stays inside that call's input.
# Pinned rules in the repo, and --error so findings exit non-zero.
pattern: '"name":"(?:Write","input":\{"file_path":"[^"]*","content|Edit","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*","old_string":"(?:[^"\\]|\\.)*","new_string|Bash","input":\{"command)":"(?:[^"\\]|\\.)*opengrep scan(?:(?:[^"\\]|\\.)*?--config[ =]\.?/?\.?opengrep(?:[^"\\]|\\.)*?--error|(?:[^"\\]|\\.)*?--error(?:[^"\\]|\\.)*?--config[ =]\.?/?\.?opengrep)'
target: trace
---
