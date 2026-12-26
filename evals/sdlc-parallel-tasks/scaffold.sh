#!/usr/bin/env bash
set -euo pipefail
for m in slugs intervals money; do
    echo "\"\"\"Helpers for $m.\"\"\"" >"$m.py"
done
git init -q
git add .
git -c user.name=dev -c user.email=dev@example.com commit -qm "feat: first version"
