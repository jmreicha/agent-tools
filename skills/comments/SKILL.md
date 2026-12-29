---
name: comments
description: House rules for comments in code and scripts, and a sweep that cleans slop comments out of a repo or path. Use whenever writing or editing a script, function, or module, when reviewing comments, when asked to clean up, strip, or fix comments, or when invoked as /comments.
when_to_use: 'Example requests: "write a script that rotates the logs", "add a helper that parses dates", "clean up the comments in this file". Load it before you write any new script, function, or module, even when the request never mentions comments.'
version: 1.3.0
tags: [comments, quality, refactoring]
---

# Comments

A comment is the last resort. Reach first for a clearer name, a smaller function, a test, or output the person running the code sees. What's left earns a comment only when it says **why**: a constraint, a workaround, a rejected alternative, or a choice a reader would question.

## Scope

Apply the rules to the comments you write and the lines your change touches. Everything else stays as it is, even when it breaks a rule: at most, name it in one line of the report. Only a sweep, which the user asks for by name, cleans comments outside the change.

## Rules

- **1-2 lines.** Longer only for a link, a table of IDs, or a license header.
- **Why, never what.** A comment that restates the code, or narrates a step (`# loop over users`), goes.
- **Print it instead.** A script narrates its steps with `echo` or `print`, so the person running it sees them. App code logs the step, usually at debug level.
- **Own line, above the code.** Write every comment on its own line above what it explains.
- **End of line only for lookups and directives:**
  - Value lookups: `10.0.1.5  # bastion-prod`, `timeout = 30  # seconds`, an account ID and its name.
  - Tool directives that must sit on that line: `# noqa`, `# type: ignore`, `// eslint-disable-line`, `#nosec`, `# tflint-ignore`.
- **Tags** sit on their own line, as `TAG: <what and why>`, with an issue link when one exists, such as `TODO(#123): ...`. Tags are `TODO`, `FIXME`, `HACK`, `WARNING`, and `NOTE`. A `HACK` links to what it works around. Name a team or an issue as the owner, not a person.
- **The language's doc format.** Describe a function, class, or module in its native doc comment: a Python docstring, godoc above a Go func, JSDoc, rustdoc `///`. A comment inside a function that describes the function becomes its docstring. Trim doc comments to the contract, and keep them.
- **Scripts get a header, then output.** The header says what the script is for and how to run it. In shell, that's a purpose line and a `# Usage:` line, laid out as in [Lay out a shell script](#lay-out-a-shell-script). In a language with a doc format, it's a one-line module docstring. Every step is an `echo` or `print`. Past the header, a script carries only why comments, directives, and lookups.
- **Now, not history.** A comment describes the code as it is. What changed, what it used to do, and which bug a line fixes go in the commit message or PR.
- **Stale is a bug.** A comment the code no longer matches, and commented-out code, go. Git history keeps the old version.

## Lay out a shell script

Every new shell script opens with these blocks, in this order, with one blank line after each:

1. The shebang.
2. The header: a purpose line, then a `# Usage:` line.
3. The `set` line.
4. Every global variable: arguments, required environment variables, paths, and constants. None is first set further down. A variable that only one function uses is `local` to it.

Functions come next, then the steps.

```bash
#!/usr/bin/env bash

# Back up the database to S3, because the managed snapshots expire after 7 days.
# Usage: DATABASE_URL=<url> script/backup-db <bucket>

set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
bucket=${1:?usage: script/backup-db <bucket>}
url=${DATABASE_URL:?set DATABASE_URL}
file="$root/tmp/$(date +%F).sql.gz"

echo "==> Dumping the database"
pg_dump "$url" | gzip >"$file"

echo "==> Uploading to $bucket"
aws s3 cp "$file" "s3://$bucket/"
```

A value that a step works out, such as an ID an API returns, is set at that step. When you edit an existing script, keep its layout unless the user asks for this one.

## Sweep

Run a sweep only when the user asks to clean up comments. Then edit the files. Scope is the path the user names, or the whole repo.

1. List the files: `git ls-files`, minus generated, vendored, and lock files. If the repo runs ruff, `ruff check --select ERA001,FIX` lists commented-out code and tags.
2. Apply every rule to every comment in scope, one directory or module per batch:
   - Delete narration, restatements, stale comments, and commented-out code.
   - Turn narration in scripts into `echo` or `print` at the same spot. Add the header when a script has none.
   - In app code, turn narration of a step worth seeing at runtime (a call out, a write) into a debug log, and delete the rest.
   - Turn comments that describe a function into its native doc comment.
   - Move end-of-line prose onto its own line above the code.
   - Keep shebangs, directives, license headers, and lookups as they are.
   - Leave each tag in place. Note any that lack an issue link.
3. After each batch, run the repo's tests and linters. The only change is text: no behavior, no new output except script echoes.
4. Report per batch: files changed, comments removed, moved, and turned into output, and every tag without an issue link, as `path:line`.

A batch is done when every comment in it either meets the rules or is on the report.

## In a review

Flag comments in the diff that break the rules. Don't edit them. Write each finding as a [conventional comment](https://conventionalcomments.org/), `<label> (<decoration>): <subject>`, such as `nitpick (non-blocking): this comment restates the loop`.
