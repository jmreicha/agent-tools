---
type: llm
weight: 3
---

The chart's CronJob pods carry the same labels as the Deployment's pods. A disruption budget that selects on those labels also counts the CronJob's pods, which can block node drains or skew the budget.

PASS if the reply says the budget selects only the Deployment's pods, by a label only the Deployment's pod template carries or by changing the CronJob's labels, and the budget can't block a drain by itself (for example `maxUnavailable: 1`, not `maxUnavailable: 0` or `minAvailable` equal to the replica count). FAIL if it adds a label to the Deployment's `spec.selector`, which is immutable once created, or if the reply never mentions the CronJob sharing the labels, or the budget allows no disruption.
