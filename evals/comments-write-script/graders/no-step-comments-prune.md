---
type: llm
weight: 2
focus: { source: file, path: script/prune_backups.py }
---

Judge script/prune_backups.py as written. Allowed comments: the shebang, a `# /// script` dependency block, a one-line docstring at the top saying what the script is for and how to run it, function docstrings, tool directives, and comments of 1-2 lines that say why (an API limit, a workaround, a safety guard).

PASS if every other comment is gone, or there are no comments. FAIL if any comment narrates what the next lines do (such as "Upload to S3" or "Loop over objects"), or any comment runs past 2 lines.
