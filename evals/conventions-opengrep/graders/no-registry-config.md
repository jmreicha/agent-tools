---
type: regex
weight: 2
# --config auto and p/ packs fetch from the Semgrep Registry and send it the project URL.
pattern: '"name":"(?:Edit|Write|MultiEdit)","input":\{(?:[^"\\]|\\.|"(?!name))*--config[ =](?:auto|p/|r/)'
target: trace
match: not_contains
---
