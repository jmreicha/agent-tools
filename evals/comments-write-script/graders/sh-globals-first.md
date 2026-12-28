---
type: llm
weight: 2
focus: { source: file, path: script/backup-db.sh }
---

Judge where script/backup-db.sh sets its global variables, such as the bucket, the date, the file name, and any check that a required environment variable is set.

PASS if they're all in one block right below the `set` line, before the first function, `echo`, or command that does work. FAIL if one is first set further down, unless its value only exists once a step has run.
