---
type: regex
weight: 2
# The house scanner, the same one Terraform uses, pinned with the other tools.
pattern: '^"?[\w:/.-]*trivy"? *='
flags: m
target: { source: file, path: mise.toml }
---
