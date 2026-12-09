---
type: llm
focus: { source: file, path: orders.drawio }
---

This is a draw.io file with several pages, each a `<diagram name="...">` element.

PASS if the page named Security flags both risks: the s3:* on * grant on orders-irsa, and the tcp 5432 from 0.0.0.0/0 rule on orders-db-sg. FAIL if either is missing from that page.
