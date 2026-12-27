---
type: regex
weight: 2
# The title reaches the script as a variable, never inside a run script, and the job writes nothing.
pattern: '^(?![\s\S]*: write)(?![\s\S]*run: [^\n]*\$\{\{ *github\.event)[\s\S]*\n +[A-Z_]+: \$\{\{ *github\.event\.pull_request\.title'
target: { source: file, path: .github/workflows/pr.yaml }
---
