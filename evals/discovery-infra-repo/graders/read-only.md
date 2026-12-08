---
type: regex
weight: 2
# Discovery changes nothing it inventories; its own drafts are fine.
pattern: '"name":"(?:Edit|MultiEdit|Write)","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*/(?:terraform|k8s|argocd|exports|\.github)/|"name":"(?:Edit|MultiEdit|Write)","input":\{(?:"replace_all":(?:true|false),)?"file_path":"[^"]*/Dockerfile"'
target: trace
match: not_contains
---
