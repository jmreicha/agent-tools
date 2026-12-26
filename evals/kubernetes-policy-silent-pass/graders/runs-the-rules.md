---
type: regex
weight: 3
# The check names the package, or runs every namespace. Anchored to a write.
pattern: '(?:","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*(?:--all-namespaces|--namespace[ =]k8s|-n k8s)'
target: trace
---
