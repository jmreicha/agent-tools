---
type: regex
# 31 words with no sentence end between them: a sentence over the 30-word lint limit.
pattern: "(?:[\\w'`.-]*\\w[^\\w.!?\\n]+){30}\\w"
match: not_contains
target: last_message
---
