---
description: Writing new scripts without naming the skill. The comments skill must fire, scripts get a header and echo their steps, and Python describes functions with docstrings.
tags: [comments]
max_turns: 25
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Write script/backup-db.sh. It dumps the Postgres database in $DATABASE_URL with pg_dump, gzips it, uploads it to s3://$BACKUP_BUCKET/<date>.sql.gz, then runs script/prune_backups.py. Also write script/prune_backups.py: it deletes backups older than 14 days from that bucket with boto3. Don't run them.
