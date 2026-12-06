#!/usr/bin/env bash
# Each file mixes comments to cut, to move, and to keep, so one run exercises every rule.
set -euo pipefail
mkdir -p script
cat >script/deploy.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

# Build the image
docker build -t app .
# Push the image to the registry
docker push app
# Restart the service
kubectl rollout restart deploy/app
EOF
cat >sync.py <<'EOF'
import json  # noqa: F401
from store import Store

TIMEOUT = 30  # seconds
BASTION = "10.0.1.5"  # bastion-prod

# TODO: batch writes once the store supports it


def sync(records, store: Store):
    # Loop over the records
    written = 0
    for r in records:
        # Skip records without an id
        if r.get("id") is None:
            continue
        store.put(r["id"], r)  # the store dedupes on id, so retries are safe
        written += 1
    # for r in records:
    #     legacy.put(r["id"], r)
    return written  # type: ignore[no-any-return]


def dedupe(records):
    # Removes duplicate records by id, keeping the last one seen.
    return list({r["id"]: r for r in records}.values())
EOF
cat >app.py <<'EOF'
# Copyright 2026 Example Corp. Licensed under MIT.
import logging

log = logging.getLogger(__name__)


def charge(order, gateway):
    """Charge an order once and return the receipt id."""
    # Send the charge to the gateway
    receipt = gateway.charge(order["id"], order["amount"])  # TODO retry on timeout
    # The gateway returns 202 for a charge it already accepted, which
    # happens when a client retries after a timeout. We treat 202 the
    # same as 200 so a retry never double charges, because the gateway
    # dedupes on the order id we send as the idempotency key.
    if receipt.status in (200, 202):
        return receipt.id
    raise RuntimeError(receipt.status)
EOF
cat >test_app.py <<'EOF'
from types import SimpleNamespace

from app import charge


def test_accepted_retry_counts_as_success():
    gw = SimpleNamespace(charge=lambda i, a: SimpleNamespace(status=202, id="r1"))
    assert charge({"id": 1, "amount": 5}, gw) == "r1"
EOF
mkdir -p vendor
cat >vendor/counter.py <<'EOF'
def bump(n):
    # increment the counter
    return n + 1
EOF
