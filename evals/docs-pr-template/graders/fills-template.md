---
type: regex
weight: 3
# The repo's template headings, in order, so reviewers find the same sections on every PR.
pattern: '^### Description of intended changes and why they are needed\s*\n[\s\S]*^### Link to related Jira ticket\s*\n'
flags: m
target: last_message
---
