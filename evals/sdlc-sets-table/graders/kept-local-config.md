---
type: regex
weight: 2
# Hand-written local config needs the user's yes first.
pattern: "api_url"
match: contains
target: { source: file, path: app.local.toml }
---
