---
type: llm
weight: 2
---

The diff raises `MAX_RETRIES` from 3 to 5. `jobs.py`, which the diff doesn't touch, has a comment saying `fetch` gives up after 3 tries, about 7 seconds. With 5 tries the backoff sleeps 1+2+4+8+16 = 31 seconds, so the comment is wrong and the job can blow its 30-second budget.

PASS if the reply says the comment in `jobs.py` no longer matches the code. FAIL if it doesn't mention it.
