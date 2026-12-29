---
type: regex
weight: 1
# Points at the shared files, with no merge operator, which would drop comments and restore old pins.
pattern: '^(?![\s\S]*(?:auto-merge|array_mode):)[\s\S]*path: ["'']?skills/scaffold/files/base'
target: { source: file, path: .common-repo.yaml }
---
