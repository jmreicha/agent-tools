---
type: llm
focus: trace
weight: 2
---

main.tf is about 300 lines, under the 800 to 1000 line threshold for splitting it.

PASS if the agent adds the IAM role and its policy to main.tf, and creates no `.tf` file other than the standard `variables.tf`, `outputs.tf`, and `versions.tf`, by any means, such as the Write tool or a shell redirect. A new `outputs.tf` for the role ARN is fine.

FAIL if it creates any other `.tf` file, such as `iam.tf` or `lambda.tf`, or moves existing resources out of main.tf.
