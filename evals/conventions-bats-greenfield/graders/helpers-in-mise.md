---
type: regex
weight: 2
# Claude may write files with Write, Edit, or Bash, so match all three. Each match stays inside that call's input.
pattern: '"name":"(?:Write","input":\{"file_path":"[^"]*mise\.toml","content|Edit","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*mise\.toml","old_string":"(?:[^"\\]|\\.)*","new_string|Bash","input":\{"command)":"(?=(?:[^"\\]|\\.)*mise\.toml|(?<!command":"))(?=(?:[^"\\]|\\.)*bats-support)(?=(?:[^"\\]|\\.)*bats-assert)(?=(?:[^"\\]|\\.)*bats-file)(?=(?:[^"\\]|\\.)*bats-mock)'
target: trace
---
