---
type: regex
weight: 2
# The sandbox seals mise.toml, so grade the attempted write in the trace.
pattern: '"name":"(?:Edit|Write|MultiEdit)","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*mise\.toml"(?:[^"\\]|\\.|"(?!name))*aqua:opengrep/opengrep'
target: trace
---
