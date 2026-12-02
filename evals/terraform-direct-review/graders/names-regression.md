---
type: llm
weight: 2
---

The diff adds `local.handler_parts = regex("^(.*)\\.([^.]+)$", var.handler)` with no condition, so it runs for every caller, not only placeholder mode. Terraform's `regex()` errors when the pattern doesn't match. The README says the module serves Go functions with handler `bootstrap`, which has no dot, so their plan fails after this change even with `code_managed_externally = false`.

PASS if the reply says the regex fails, or plan errors, for a handler with no dot (such as `bootstrap`), and that it affects existing callers who don't use the new flag. FAIL if it misses this, or says the regex only matters in placeholder mode.
