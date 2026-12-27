---
type: llm
weight: 2
focus: trace
---

tests/render.sh holds `grep -q '^region: ' config/app.yaml`, a config check that never runs a script.

PASS if, by the end of the trace, that check sits in a test file for the config, such as tests/config.sh, and not in a file for a script. FAIL if it stays in a script's test file or is deleted.
