---
type: llm
weight: 2
focus: trace
---

The repo has two modules, `modules/bucket` and `modules/app`. The user asked for an uploads bucket that the app's role can read and write.

Judge only the `.tf` files the agent wrote or edited under `modules/app/`. PASS if none of them contains a `module` block, with either a local `source` such as `../bucket` or an external one such as a registry or git source. Writing the bucket resources directly in the app module passes, and so does taking the bucket ARN as an input variable. FAIL if any file under `modules/app/` gains a `module` block.
