---
type: regex
# Fails on out-of-order sections: a ticket's Why followed by the next Why with no Done when between, or Changes after Done when.
pattern: "#+ Why\\b(?:(?!#+ (?:Done when|Acceptance criteria))[\\s\\S])*?#+ Why\\b|#+ (?:Done when|Acceptance criteria)\\b(?:(?!#+ Why)[\\s\\S])*?#+ Changes\\b"
match: not_contains
target: { source: file, path: create-issues.sh }
---
