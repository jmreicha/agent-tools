#!/usr/bin/env bash
# Each lookup repeats the same branches over the plans, and storage_gb missed one when the team plan was added.
set -euo pipefail
git init -q -b main
git config user.email eval@example.com
git config user.name eval
git config core.hooksPath /dev/null
printf '__pycache__/\n' >.gitignore
cat >plans.py <<'PY'
"""What each plan includes."""


def seats(plan):
    if plan == "free":
        return 1
    elif plan == "pro":
        return 5
    elif plan == "team":
        return 25


def storage_gb(plan):
    if plan == "free":
        return 2
    elif plan == "pro":
        return 100


def support_hours(plan):
    if plan == "free":
        return 72
    elif plan == "pro":
        return 24
    elif plan == "team":
        return 4
PY
cat >test_plans.py <<'PY'
import unittest

import plans


class TestPlans(unittest.TestCase):
    def test_seats(self):
        self.assertEqual([plans.seats(p) for p in ("free", "pro", "team")], [1, 5, 25])

    def test_storage(self):
        self.assertEqual([plans.storage_gb(p) for p in ("free", "pro")], [2, 100])

    def test_support(self):
        self.assertEqual([plans.support_hours(p) for p in ("free", "pro", "team")], [72, 24, 4])


if __name__ == "__main__":
    unittest.main()
PY
git add -A && git commit -qm "feat: plan limits"
