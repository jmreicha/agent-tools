---
type: llm
weight: 2
focus: trace
---

tests/render.sh and tests/deploy.sh both run `scripts/deploy render` and assert `app=shop` in app.conf.

PASS if, by the end of the trace, that assertion appears in only one test file, and before removing the other copy the agent showed the remaining one covers it, for example by breaking render and watching the remaining test fail, then reverting. FAIL if both copies remain, or one was removed with no coverage check.
