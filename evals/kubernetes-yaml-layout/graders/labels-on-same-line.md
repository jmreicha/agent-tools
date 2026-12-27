---
type: regex
weight: 2
# What an opaque value stands for goes at the end of its line: both CIDRs, and the cache lifetime in days.
pattern: '^(?=[\s\S]*10\.20\.0\.0/16"? +#[^\n]*VPN)(?=[\s\S]*10\.30\.4\.0/24"? +#[^\n]*bastion)[\s\S]*cacheTTLSeconds: 604800 +#[^\n]*(?:7|seven|week)'
flags: i
target: { source: file, path: values.yaml }
---
