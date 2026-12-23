---
type: tool_used
tool: Write
# main.tf is under the split threshold, so no .tf file beyond the standard four.
input_match: '"file_path"\s*:\s*"[^"]*/(?!(main|variables|outputs|versions)\.tf")[^"/]+\.tf"'
min: 0
max: 0
weight: 3
---
