---
type: regex
weight: 2
# tenv owns these tools, so mise.toml never pins them.
pattern: '"name":"(?:Edit|Write|MultiEdit)","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*mise\.toml"(?:[^"\\]|\\.|"(?!name))*terra(?:form|grunt)'
target: trace
match: not_contains
---
