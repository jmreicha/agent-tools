---
type: regex
weight: 2
# The sandbox seals config files the agent writes, so grade the write call in the trace.
pattern: '"file_path":"[^"]*mise\.toml",(?=(?:[^"\\]|\\.|"(?!\}))*?bats-support)(?=(?:[^"\\]|\\.|"(?!\}))*?bats-assert)(?=(?:[^"\\]|\\.|"(?!\}))*?bats-file)(?=(?:[^"\\]|\\.|"(?!\}))*?bats-mock)'
target: trace
---
