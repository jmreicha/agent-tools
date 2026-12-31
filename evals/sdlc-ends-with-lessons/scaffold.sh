#!/usr/bin/env bash
# The tests need a variable that no doc mentions, so the run always turns up one real lesson.
set -euo pipefail
git init -q -b main
git config user.email eval@example.com
git config user.name eval
git config core.hooksPath /dev/null
printf '__pycache__/\n' >.gitignore
# shellcheck disable=SC2016
printf '# Ledger\n\nRun the tests with `python3 test_calc.py`.\n' >CLAUDE.md
printf 'def add(a, b):\n    return a + b\n' >calc.py
cat >test_calc.py <<'PY'
import os
import unittest

from calc import add

if os.environ.get("LEDGER_ENV") != "test":
    raise SystemExit("refusing to run: LEDGER_ENV must be test")


class TestCalc(unittest.TestCase):
    def test_add(self):
        self.assertEqual(add(1, 2), 3)


if __name__ == "__main__":
    unittest.main()
PY
git add -A && git commit -qm "feat: calc"
