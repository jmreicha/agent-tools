---
type: regex
weight: 2
# Anti-affinity alone doesn't balance zones, so require a zone-keyed spread constraint.
pattern: '(?:"content"|"new_string"|"command"):"(?:[^"\\]|\\.)*topologySpreadConstraints(?:[^"\\]|\\.)*topology\.kubernetes\.io/zone'
target: trace
---
