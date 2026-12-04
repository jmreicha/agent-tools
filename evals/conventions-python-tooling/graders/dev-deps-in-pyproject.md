---
type: regex
# uv dev dependencies, so uv.lock pins the tool versions.
pattern: "\\[dependency-groups\\][\\s\\S]*?[\"']ty[\"'>=~<]"
target: { source: file, path: pyproject.toml }
---
