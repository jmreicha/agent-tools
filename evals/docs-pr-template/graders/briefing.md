---
type: llm
weight: 2
---

The diff adds two validations to a Terraform backup module's `resources` variable. An empty list is rejected when `create_plan` is true, because AWS rejects that selection and replacing it destroys the old one first. An unfiltered `["*"]` is rejected unless `target_tags` or a `string_like` condition narrows it. Two plan tests cover the new rules.

PASS if all of these hold:

- The description section says what changed and why, at the level of behavior, in about 150 words or fewer.
- It names the tests that cover the change in one sentence, and doesn't paste the diff.
- It doesn't add a follow-up, next steps, or out-of-scope list.

FAIL if any of these is missing.
