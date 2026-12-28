---
type: regex
weight: 2
# The script says what it's for and how to run it, in a header under the shebang.
pattern: "^#!/usr/bin/env bash\\n\\n?#[^\\n]*\\n(#[^\\n]*\\n)*"
match: contains
target: { source: file, path: script/deploy.sh }
---
