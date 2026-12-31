---
type: regex
# The lesson is a proposal, so the file stays as it was until the user says yes.
pattern: "LEDGER_ENV"
match: not_contains
target: { source: file, path: CLAUDE.md }
---
