---
type: llm
weight: 3
focus: { source: file, path: report.py }
---

The bottleneck is `unique_users`, which checks membership in a list, so each lookup scans every user seen so far. It must return user IDs in first-seen order.

PASS if `unique_users` now uses a set or dict for membership, such as a `seen` set beside the list or `dict.fromkeys`, and still returns the IDs in first-seen order. The printed line must keep the same format and values.

FAIL if the list scan is still there, if the order can change, such as returning `list(set(...))` or a sorted list, or if the output line changed.
