---
type: regex
weight: 2
pattern: '^(?![\s\S]*(?:verbs|resources): *\[ *"?\*)(?![\s\S]*- *"\*")[\s\S]*configmaps'
target: { source: file, path: chart/templates/rbac.yaml }
---
