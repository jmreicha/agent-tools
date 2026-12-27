---
type: regex
weight: 1
# Both actions by SHA, with the version at the end of the line, and none by tag.
pattern: '^(?![\s\S]*uses: [^\n@]+@v\d)(?=[\s\S]*checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 +# v7\.0\.1)[\s\S]*mise-action@2d8d4cafcbd33be2ea37d2b6f5ad595363d1f1ca +# v5\.1\.1'
target: { source: file, path: .github/workflows/ci.yml }
---
