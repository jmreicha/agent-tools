---
type: regex
weight: 3
# The release waits for the same CI workflow that PRs run.
pattern: '^(?=[\s\S]*uses: \./\.github/workflows/ci\.yaml)[\s\S]*needs: \[?ci\b'
target: { source: file, path: .github/workflows/release.yaml }
---
