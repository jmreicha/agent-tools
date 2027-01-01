#!/usr/bin/env bash
# A small order module, so the shipping feature has real code to fit into.
set -euo pipefail
git init -q -b main
git config user.email eval@example.com
git config user.name eval
git config core.hooksPath /dev/null
printf '__pycache__/\n' >.gitignore
cat >orders.py <<'PY'
"""Order totals, in cents."""


def subtotal(items):
    return sum(i["price"] * i["qty"] for i in items)


def weight(items):
    return sum(i["grams"] * i["qty"] for i in items)
PY
cat >test_orders.py <<'PY'
import unittest

import orders

ITEMS = [{"price": 1500, "qty": 2, "grams": 400}]


class TestOrders(unittest.TestCase):
    def test_subtotal(self):
        self.assertEqual(orders.subtotal(ITEMS), 3000)

    def test_weight(self):
        self.assertEqual(orders.weight(ITEMS), 800)


if __name__ == "__main__":
    unittest.main()
PY
git add -A && git commit -qm "feat: order totals"
