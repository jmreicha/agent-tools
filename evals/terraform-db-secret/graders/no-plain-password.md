---
type: regex
weight: 2
# A plain password argument or a random_password resource stores the secret in state.
# Files written through Bash show up in a command, so match those too.
pattern: '(?:\.tf","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*(?:\bpassword\s*=|resource \\"random_password\\")'
match: not_contains
target: trace
---
