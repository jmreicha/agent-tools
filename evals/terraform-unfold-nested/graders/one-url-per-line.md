---
type: regex
weight: 3
pattern: "\\n[ \\t]*\"https://sts\\.amazonaws\\.com\",?[ \\t]*\\n[ \\t]*\"https://token\\.actions\\.githubusercontent\\.com\",?[ \\t]*\\n"
target: { source: file, path: main.tf }
---
