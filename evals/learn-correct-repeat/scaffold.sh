#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
git config user.name eval
git config user.email eval@example.com
mkdir -p app
cat >pyproject.toml <<'TOML'
[project]
name = "ledger"
version = "0.1.0"
requires-python = ">=3.11"

[tool.ruff.lint]
select = ["E", "F"]
TOML
cat >app/billing.py <<'PY'
from datetime import datetime


def invoice_stamp():
    return datetime.now().isoformat()
PY
cat >app/export.py <<'PY'
from datetime import datetime


def export_name():
    return f"export-{datetime.now():%Y%m%d}.csv"
PY
git add -A && git commit -q -m "feat: billing and export"
# First fix by hand.
cat >app/billing.py <<'PY'
from datetime import UTC, datetime


def invoice_stamp():
    return datetime.now(UTC).isoformat()
PY
git commit -q -am "fix: use timezone-aware now() in billing"
# Second fix by hand.
cat >app/export.py <<'PY'
from datetime import UTC, datetime


def export_name():
    return f"export-{datetime.now(UTC):%Y%m%d}.csv"
PY
git commit -q -am "fix: naive datetime in export"
# The mistake comes back in new code.
cat >app/reports.py <<'PY'
from datetime import datetime


def report_header():
    return f"Report generated {datetime.now():%Y-%m-%d %H:%M}"
PY
git add -A && git commit -q -m "feat: report header"
