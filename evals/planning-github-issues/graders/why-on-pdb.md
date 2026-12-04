---
type: regex
# Guards the not_contains check against a rephrased bullet it wouldn't see.
pattern: "PodDisruptionBudget[^\\n]*(?:\\b(?:because|so|since|which)\\b|[.:;\u2014\u2013][ \\t]+\\S)"
target: { source: file, path: create-issues.sh }
---
