---
type: regex
weight: 1
# Every key is still there, with its comment directly above.
pattern: '# Must match the folder name\.\nclusterName: lab[\s\S]*# Without it, the cluster tracks main\.\ngitRevision: v2\.1\.0[\s\S]*# Each one listed gets installed\.\ncomponents:'
target: { source: file, path: values.yaml }
---
