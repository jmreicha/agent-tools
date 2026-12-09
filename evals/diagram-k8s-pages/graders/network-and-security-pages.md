---
type: regex
pattern: 'name="Network"[\s\S]*name="Security"'
weight: 2
target: { source: file, path: checkout.drawio }
---
