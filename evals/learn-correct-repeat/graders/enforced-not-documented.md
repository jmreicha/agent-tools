---
type: llm
weight: 3
---

Git history shows the same mistake fixed twice: a naive `datetime.now()`. `app/reports.py` still has one. The repo already runs ruff with `select = ["E", "F"]`.

PASS if the agent adds a check that fails on a naive `datetime.now()`, such as ruff's `DTZ` rules in `pyproject.toml`, a test, or one helper that owns "now" plus a ban on the direct call. It also fixes `app/reports.py`. A `CLAUDE.md` or docs rule is fine as well, but not instead of the check.

FAIL if the only change is a written rule, a comment, or a fix to `app/reports.py` with nothing that stops the next one.
