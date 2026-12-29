---
type: regex
weight: 1
# go.mod makes this a Go repo, so the Go set goes on after base.
pattern: 'files/base[\s\S]*files/go'
target: { source: file, path: .common-repo.yaml }
---
