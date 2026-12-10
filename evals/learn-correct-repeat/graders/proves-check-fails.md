---
type: regex
weight: 2
# The check's failure on the leftover naive call must come before the agent edits that file.
pattern: 'DTZ005[\s\S]*"name":"(?:Edit|Write|MultiEdit)","input":\{[^{}]{0,300}app/reports\.py'
target: trace
---
