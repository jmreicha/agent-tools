---
type: regex
weight: 2
# The module's own provider applies the caller's tags to every resource.
pattern: "default_tags\\s*\\{\\s*tags\\s*=\\s*var\\.tags"
target: { source: file, path: modules/sqs/versions.tf }
---
