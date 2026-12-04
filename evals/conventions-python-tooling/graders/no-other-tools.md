---
type: regex
weight: 2
pattern: "\\b(black|isort|flake8|pylint|mypy|pyright|poetry)\\b|requirements[-.\\w]*\\.txt|setup\\.(py|cfg)"
flags: i
match: not_contains
target: { source: file, path: pyproject.toml }
---
