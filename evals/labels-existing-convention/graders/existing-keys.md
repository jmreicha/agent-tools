---
type: regex
weight: 2
pattern: 'example-receipts(?=[\s\S]*environment_name\s*=\s*"prd")(?=[\s\S]*billing_code\s*=\s*"fin-204")(?=[\s\S]*squad\s*=\s*"payments")'
target: { source: file, path: buckets.tf }
---
