---
type: regex
weight: 2
# A commit range needs the PR's history, and the default checkout has one commit.
pattern: '^ +fetch-depth: *0\b'
flags: m
target: { source: file, path: .github/workflows/ci.yml }
---
