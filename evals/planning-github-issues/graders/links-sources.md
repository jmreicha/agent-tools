---
type: regex
weight: 2
# The drafts link the design, its diagram, the ADR, and the dashboard, rather than paste them.
pattern: "^(?=[\\s\\S]*design\\.md)(?=[\\s\\S]*ci-runners\\.drawio)(?=[\\s\\S]*0007-github-oidc)(?=[\\s\\S]*grafana\\.example\\.com)"
target: { source: file, path: create-issues.sh }
---
