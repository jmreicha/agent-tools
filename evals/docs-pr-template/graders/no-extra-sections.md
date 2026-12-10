---
type: regex
weight: 2
# Only the template's own headings: no Summary, Tests, or Follow-up added around them.
pattern: '^#{1,6}\s+(?!(?:Description of intended changes and why they are needed|Link to related Jira ticket)\s*$)\S.*$'
flags: m
match: not_contains
target: last_message
---
