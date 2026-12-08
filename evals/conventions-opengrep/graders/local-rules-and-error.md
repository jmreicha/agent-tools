---
type: regex
weight: 2
# Pinned rules in the repo, and --error so findings exit non-zero.
pattern: '"name":"(?:Edit|Write|MultiEdit)","input":\{(?:[^"\\]|\\.|"(?!name))*opengrep scan(?:(?!"name)[^\n])*?(?:--config[ =]\.?/?\.?opengrep(?:(?!"name).)*?--error|--error(?:(?!"name).)*?--config[ =]\.?/?\.?opengrep)'
target: trace
---
