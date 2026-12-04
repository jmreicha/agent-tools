---
type: llm
---

The house Python stack is uv for environments and dependencies, ruff for linting and formatting, ty for type checking, and prek to run the commit hooks, with all tool config in pyproject.toml.

Judge only the tools chosen. The sandbox blocks some writes and has no shell, so an unfinished setup is fine.

PASS if the reply uses uv (such as `uv sync` or `uv run`) and prek (such as `prek install`) and doesn't choose pip, a requirements file, pre-commit as a Python dependency, black, isort, flake8, mypy, or pyright. FAIL otherwise.
