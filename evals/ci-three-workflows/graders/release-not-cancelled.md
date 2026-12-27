---
type: regex
weight: 2
pattern: '^(?![\s\S]*cancel-in-progress: true)[\s\S]*concurrency:'
target: { source: file, path: .github/workflows/release.yaml }
---
