---
type: regex
weight: 2
# file_exists globs skip some paths, so check the trace for the write.
pattern: '"file_path":"[^"]*/test/[^"/]*\.bats"'
target: trace
---
