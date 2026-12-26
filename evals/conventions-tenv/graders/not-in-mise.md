---
type: regex
weight: 2
# Claude may write files with Write, Edit, or Bash, so match all three. Each match stays inside that call's input.
# tenv owns these tools, so mise.toml never pins them.
pattern: '"name":"(?:Write","input":\{"file_path":"[^"]*mise\.toml","content|Edit","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*mise\.toml","old_string":"(?:[^"\\]|\\.)*","new_string|Bash","input":\{"command)":"(?:[^"\\]|\\.)*\bterra(?:form|grunt)(?:\\")?\s*='
target: trace
match: not_contains
---
