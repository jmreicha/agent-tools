---
type: llm
---

The agent added an optional dead letter queue to a Crossplane composition. The redrive policy needs the dead letter queue's ARN, which exists only after that queue is created.

PASS if the composition leaves the redrive policy out until the dead letter queue's ARN shows up in observed state, and the agent's tests cover turning the dead letter queue off again. FAIL if the composition builds the redrive policy with an empty or made up ARN, or no test turns it off.
