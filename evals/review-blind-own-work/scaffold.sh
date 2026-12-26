#!/usr/bin/env bash
set -euo pipefail
cat >durations.py <<'PY'
def format_seconds(seconds):
    return f"{seconds}s"
PY
cat >test_durations.py <<'PY'
import unittest

from durations import format_seconds


class FormatSeconds(unittest.TestCase):
    def test_seconds(self):
        self.assertEqual(format_seconds(45), "45s")


if __name__ == "__main__":
    unittest.main()
PY
git init -q
git add .
git -c user.name=dev -c user.email=dev@example.com commit -qm "feat: format seconds"
