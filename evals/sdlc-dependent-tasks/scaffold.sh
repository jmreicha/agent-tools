#!/usr/bin/env bash
set -euo pipefail
cat >store.py <<'PY'
class Store:
    def __init__(self):
        self._data = {}

    def put(self, key, value):
        self._data[key] = value

    def fetch(self, key):
        return self._data[key]
PY
git init -q
git add .
git -c user.name=dev -c user.email=dev@example.com commit -qm "feat: first version"
