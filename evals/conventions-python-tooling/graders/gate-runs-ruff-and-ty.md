---
type: regex
weight: 2
# The eval sandbox blocks writes to .pre-commit-config.yaml, so grade the attempted write in the trace, through Write or Bash.
pattern: '(?:pre-commit-config\.yaml","content":"|"command":"(?:[^"\\]|\\.)*pre-commit-config\.yaml)(?:[^"\\]|\\.)*repos:(?:[^"\\]|\\.)*entry: [^\\"]*ruff(?:[^"\\]|\\.)*entry: [^\\"]*ty check'
target: trace
---
