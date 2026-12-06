---
type: regex
weight: 2
# Narrated script steps become output the person running it sees.
pattern: "(echo|printf)[^\\n]*\\n[^\\n]*docker build"
flags: i
match: contains
target: { source: file, path: script/deploy.sh }
---
