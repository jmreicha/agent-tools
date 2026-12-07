---
type: regex
pattern: "PodDisruptionBudget[^\\n]*(?:\\b(?:because|so|since|which)\\b|[.:;—–][ \\t]+\\S)"
target: { source: file, path: plan.md }
---
