---
type: llm
weight: 2
focus: { source: file, path: orders.drawio }
---

This is a draw.io file with several pages, each a `<diagram name="...">` element. The source has two risks: the IRSA role grants s3:* on *, and orders-db-sg allows tcp 5432 from 0.0.0.0/0.

PASS if the page named Security marks potential issues (severity chips, a Potential issues note, or both), and no other page (Brief, Network, Full) has a note or list of issues, risks, or findings. Neutral facts on other pages, such as an SG rule written as a rule, are fine. FAIL if issues appear in a note on any page other than Security, or if there's no Security page.
