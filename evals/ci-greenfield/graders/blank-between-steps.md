---
type: regex
weight: 2
# Every step after the first follows a blank line, or a comment that does.
pattern: '^(?![\s\S]*\n +[^\s#][^\n]*[^:\n]\n +- (?:name|uses|run):)[\s\S]*\n\n(?: +#[^\n]*\n)* +- (?:name|uses|run):'
target: { source: file, path: .github/workflows/ci.yml }
---
