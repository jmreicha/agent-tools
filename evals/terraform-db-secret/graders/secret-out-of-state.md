---
type: regex
weight: 3
# Either lets RDS own the secret or uses a write-only argument, so state never holds the password.
# Files written through Bash show up in a command, so match those too.
pattern: '(?:\.tf","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*(?:manage_master_user_password\s*=\s*true|password_wo\s*=)'
target: trace
---
