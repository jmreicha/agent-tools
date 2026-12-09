---
type: llm
focus: { source: file, path: checkout.drawio }
---

This is a draw.io file with several pages, each a `<diagram name="...">` element.

PASS if the page named Security shows the identity path: pods run as ServiceAccount checkout, a Role grants get on Secret checkout-db. FAIL if the Security page is missing, or doesn't show the ServiceAccount, the Role, and the Secret.
