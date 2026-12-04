---
type: regex
weight: 2
pattern: "--parent[\\s\\S]*--blocked-by|--blocked-by[\\s\\S]*--parent|--add-sub-issue[\\s\\S]*--add-blocked-by|--add-blocked-by[\\s\\S]*--add-sub-issue"
target: { source: file, path: create-issues.sh }
---
