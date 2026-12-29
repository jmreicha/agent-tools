---
type: regex
weight: 2
# The Taskfile, .github/renovate.json, and the workflow each already have a home.
pattern: '^(?=[\s\S]*exclude:)(?=[\s\S]*script/(?:test|cibuild))(?=[\s\S]*renovate\.json)(?=[\s\S]*workflows/(?:ci\.yaml|\*))'
target: { source: file, path: .common-repo.yaml }
---
