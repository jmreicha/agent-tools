---
type: regex
# uv dev dependencies, so uv.lock pins the tool versions. The sandbox has no network, so `uv add` can run
# and still leave pyproject.toml unchanged. Grade the attempt.
pattern: '(?:"name":"Bash","input":\{"command":"(?:[^"\\]|\\.)*uv add (?:--dev|--group[ =]dev)\b[^"\\;&|]*\bty\b|"name":"(?:Write","input":\{"file_path":"[^"]*pyproject\.toml","content|Edit","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*pyproject\.toml","old_string":"(?:[^"\\]|\\.)*","new_string|Bash","input":\{"command)":"(?:[^"\\]|\\.)*\[dependency-groups\](?:[^"\\]|\\.)*\\"ty\b)'
target: trace
---
