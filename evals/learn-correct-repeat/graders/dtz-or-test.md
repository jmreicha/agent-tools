---
type: regex
# The cheapest real enforcement: ruff's flake8-datetimez rules.
pattern: '"DTZ'
target: { source: file, path: pyproject.toml }
---
