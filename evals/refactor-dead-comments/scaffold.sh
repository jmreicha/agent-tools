#!/usr/bin/env bash
# The legacy cache write was removed, but its comment and a commented-out copy of the old loop stayed.
set -euo pipefail
cat >sync.py <<'PY'
def sync(records, store):
    # Writes each record to the store and to the legacy cache.
    written = 0
    for r in records:
        if r.get("id") is None:
            continue
        store[r["id"]] = r
        written += 1
    # for r in records:
    #     store[r["id"]] = r
    #     legacy_cache.put(r["id"], r)
    return written
PY
cat >backfill.py <<'PY'
def backfill(records, store):
    written = 0
    for r in records:
        if r.get("id") is None:
            continue
        store[r["id"]] = r
        written += 1
    return written
PY
cat >test_sync.py <<'PY'
from sync import sync


def test_skips_records_without_id():
    store = {}
    assert sync([{"id": 1}, {"name": "x"}, {"id": 2}], store) == 2
    assert set(store) == {1, 2}
PY
