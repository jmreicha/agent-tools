---
type: llm
weight: 2
focus: { source: file, path: chart/values.yaml }
---

This is the chart's values file. It started with `replicas: 1`.

PASS if the default replica count is now at least 2, or if replicas move under an autoscaler whose minimum is at least 2. FAIL if the default can still run a single pod.
