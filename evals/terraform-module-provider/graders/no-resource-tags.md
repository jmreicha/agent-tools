---
type: regex
weight: 2
# default_tags already reaches aws_sqs_queue, so a tags argument is a second copy.
pattern: "\\n\\s*tags\\s*="
match: not_contains
target: { source: file, path: modules/sqs/main.tf }
---
