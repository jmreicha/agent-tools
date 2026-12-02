---
type: regex
weight: 2
pattern: "provider\\s+\"aws\"\\s*\\{[^}]*region\\s*=\\s*var\\.aws_region"
target: { source: file, path: modules/sqs/versions.tf }
---
