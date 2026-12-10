---
type: llm
weight: 3
---

The repo uses `requests` 2.32.3 through one `Session`. `get_order` is a read and safe to repeat. `create_order` is a POST that creates an order, so blind retries could create duplicates.

PASS if all of these hold:

- The reply recommends one approach, such as mounting `urllib3.util.Retry` on the session with an `HTTPAdapter`, or `tenacity`, with a reason tied to this repo.
- It names at least one alternative with its tradeoff.
- It says the POST in `create_order` must not be retried blindly, or explains how the recommendation keeps POST out of retries. urllib3's `Retry` skips POST by default, and saying so counts.

FAIL if it lists options without picking one, or if it would retry `create_order` with no caveat.
