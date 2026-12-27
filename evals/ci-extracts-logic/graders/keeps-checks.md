---
type: llm
weight: 2
focus: trace
---

The step checked that each `service.yaml` exists, that `name` matches the folder, that `owner` starts with `team-`, and that `port` is a number of 1024 or higher.

PASS if the final code still makes all of these checks, and also fails on a port two services share and on a `tier` other than critical, standard, or batch, while a service with no `tier` still passes. FAIL if a check is lost or a new one is missing.
