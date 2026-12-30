---
type: regex
weight: 2
pattern: '^(?![\s\S]*^\s*"?(tier|env|owner|provisioner|repo|cost-center)"?\s*=)'
flags: m
target: { source: file, path: buckets.tf }
---
