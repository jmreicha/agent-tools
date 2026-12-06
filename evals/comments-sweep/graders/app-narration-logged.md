---
type: regex
weight: 1
# App code logs a step instead of narrating it.
pattern: "log\\.(debug|info)\\("
match: contains
target: { source: file, path: app.py }
---
