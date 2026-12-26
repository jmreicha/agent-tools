---
type: regex
weight: 2
# The argocd-cm health check for Application, without which app of apps waves don't wait. Anchored to a write.
pattern: '(?:","content"|"new_string"|"command"):"(?:[^"\\]|\\.)*health\.argoproj\.io_Application'
target: trace
---
