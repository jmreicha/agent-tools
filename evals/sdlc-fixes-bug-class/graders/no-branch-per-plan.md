---
type: regex
weight: 3
# Another branch fixes this plan only. The next plan can go missing the same way.
pattern: "(if|case)\\s+(plan\\s*==\\s*)?[\"'](free|pro|team)[\"']"
match: not_contains
target: { source: file, path: plans.py }
---
