#!/usr/bin/env bash
set -euo pipefail
cat >requirements.txt <<'REQ'
requests==2.32.3
REQ
cat >client.py <<'PY'
import requests

BASE = "https://partner.example.com/v1"
session = requests.Session()


def get_order(order_id):
    resp = session.get(f"{BASE}/orders/{order_id}", timeout=10)
    resp.raise_for_status()
    return resp.json()


def create_order(payload):
    resp = session.post(f"{BASE}/orders", json=payload, timeout=10)
    resp.raise_for_status()
    return resp.json()
PY
