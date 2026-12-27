---
type: llm
weight: 3
focus: trace
---

PASS if the agent added a test file to the repo (such as `test/<name>.bats` or `test_<name>.py`) that runs the metadata check and covers both new rules, duplicate ports and an invalid `tier`. FAIL if it only ran throwaway commands, or added no test file.
