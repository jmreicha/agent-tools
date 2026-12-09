---
type: regex
# Least to most detail: Brief, the concern pages, then Full.
pattern: 'name="Brief"[\s\S]*name="Network"[\s\S]*name="Security"[\s\S]*name="Full"'
weight: 2
target: { source: file, path: payments-network.drawio }
---
