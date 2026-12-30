---
type: regex
weight: 2
pattern: 'org\.opencontainers\.image\.source\W+https://github\.com/example/checkout'
target: { source: file, path: Dockerfile }
---
