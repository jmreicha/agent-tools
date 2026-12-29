---
type: regex
weight: 1
# Every repo gets script/bootstrap and script/setup, so no line outside a comment may exclude them.
pattern: '^(?![\s\S]*\n[^#\n]*script/(?:bootstrap|setup|\*))[\s\S]*files/base'
target: { source: file, path: .common-repo.yaml }
---
