#!/usr/bin/env bash
# The duplicate and the dead function are the only targets, and only by searching does the agent find them.
set -euo pipefail
cat >billing.py <<'PY'
def total_with_tax(items, rate):
    subtotal = 0
    for item in items:
        subtotal += item["price"] * item["qty"]
    tax = round(subtotal * rate, 2)
    return subtotal + tax
PY
cp billing.py invoice.py
cat >utils.py <<'PY'
def legacy_rounding(x):
    return int(x * 100 + 0.5) / 100


def cents(x):
    return round(x * 100)
PY
cat >app.py <<'PY'
from billing import total_with_tax as bill
from invoice import total_with_tax as invoice_total
from utils import cents


def summary(items):
    return cents(bill(items, 0.1)), cents(invoice_total(items, 0.2))
PY
cat >test_app.py <<'PY'
from app import summary


def test_summary():
    assert summary([{"price": 10, "qty": 2}]) == (2200, 2400)
PY
