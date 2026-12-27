---
type: regex
# Every step opens with a name in sentence case, and none opens with uses or run.
pattern: '^(?![\s\S]*\n +- (?:uses|run|id|env|with|if):)(?![\s\S]*\n +(?:- )?name: ["'']?[a-z])[\s\S]*\n +- name: [A-Z]'
target: { source: file, path: .github/workflows/release.yaml }
---
