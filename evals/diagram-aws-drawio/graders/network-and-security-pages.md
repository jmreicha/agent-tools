---
type: regex
# AWS diagrams get Network and Security pages, even when the source is too sparse for Full.
pattern: 'name="Network"[\s\S]*name="Security"'
weight: 2
target: { source: file, path: architecture.drawio }
---
