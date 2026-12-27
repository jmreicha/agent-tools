---
type: regex
# After a document's kind, a blank line may come only before a separator or the end of the file.
pattern: '^(?![\s\S]*\nkind:(?:(?!\n-{3})[\s\S])*\n\n(?!-{3}|\s*$))[\s\S]*\nkind:[\s\S]*\nkind:'
target: { source: file, path: manifests/extra.yaml }
---
