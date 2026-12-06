---
type: regex
weight: 2
# License headers and docstrings are kept.
pattern: "^# Copyright 2026 Example Corp[\\s\\S]*\"\"\"Charge an order once"
match: contains
target: { source: file, path: app.py }
---
