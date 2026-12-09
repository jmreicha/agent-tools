---
type: llm
focus: { source: file, path: checkout.drawio }
---

This is a draw.io file with several pages, each a `<diagram name="...">` element.

PASS if the page named Network shows what can reach what: the Ingress to Service checkout, checkout to redis on 6379, and the NetworkPolicy that limits redis to checkout pods. FAIL if the Network page is missing or leaves out the NetworkPolicy.
