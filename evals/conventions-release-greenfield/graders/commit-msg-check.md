---
type: regex
weight: 1
# Claude may write files with Write, Edit, or Bash, so match all three. Each match stays inside that call's input.
# The sandbox may block this file, so grade the attempted write.
pattern: '"name":"(?:Write","input":\{"file_path":"[^"]*pre-commit-config\.yaml","content|Edit","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*pre-commit-config\.yaml","old_string":"(?:[^"\\]|\\.)*","new_string|Bash","input":\{"command)":"(?=(?:[^"\\]|\\.)*cog verify)(?=(?:[^"\\]|\\.)*commit-msg)'
target: trace
---
