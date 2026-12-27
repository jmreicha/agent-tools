---
type: regex
weight: 2
# Every root key after the first follows a blank line, or a comment that does.
pattern: '^(?![\s\S]*\n(?: [^\n]*|name:[^\n]*)\n(?:on|permissions|concurrency|jobs):)[\s\S]*\n\n(?:#[^\n]*\n)*permissions:[\s\S]*\n\n(?:#[^\n]*\n)*jobs:'
target: { source: file, path: .github/workflows/ci.yml }
---
