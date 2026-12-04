# Python

The house Python stack is uv, ruff, ty, and prek, with all project and tool config in `pyproject.toml`.

A repo already on another tool keeps it: Poetry, pip-tools, black, isort, flake8, mypy, or pyright. Add to what's there, in its style. Offer once to migrate to the house tool, and migrate only when the user agrees.

## Tools

| Job                       | Tool                     | Not                                                         |
| ------------------------- | ------------------------ | ----------------------------------------------------------- |
| Python, venvs, deps, runs | uv                       | pip, pipx, virtualenv, Poetry, `requirements.txt`           |
| Lint and format           | ruff (`check`, `format`) | black, isort, flake8, pylint                                |
| Type check                | ty (`ty check`)          | mypy, pyright                                               |
| Commit gate               | prek                     | plain `pre-commit`, where prek is installed                 |
| Config                    | `pyproject.toml`         | `setup.py`, `setup.cfg`, `ruff.toml`, `ty.toml`, `mypy.ini` |

## pyproject.toml

One file holds the project, its dependencies, and every tool's config. ruff and ty are dev dependencies, so `uv.lock` pins their versions and Renovate bumps them with everything else.

```toml
[project]
name = "slugify"
version = "0.1.0"
requires-python = ">=3.12"
dependencies = []

[dependency-groups]
dev = ["pytest", "ruff", "ty"]

[tool.ruff]
line-length = 100

[tool.ruff.lint]
extend-select = ["I", "B", "UP"]

[tool.ty.rules]
# Raise or relax single rules here; ty reads requires-python for the target version.
```

- Add dependencies with `uv add <pkg>` and dev tools with `uv add --dev <pkg>`, never by hand-editing versions.
- Commit `uv.lock`. `script/bootstrap` runs `uv sync`.
- Run everything through uv: `uv run pytest`, `uv run ruff check`, `uv run ty check`.
- mise pins uv and prek, which are repo tools, not Python dependencies. Never add `pre-commit` or `prek` to `pyproject.toml`. Pin Python in `mise.toml` or with `uv python pin`, not both. See [mise.md](mise.md).

## Gate

Local hooks call the locked tools through uv, so the gate and CI run the versions in `uv.lock`. Fix before format, per ruff's docs.

```yaml
- id: ruff-check
  name: lint python (ruff)
  entry: uv run --frozen ruff check --fix
  language: system
  types_or: [python, pyi]
  priority: 1
- id: ruff-format
  name: format python (ruff)
  entry: uv run --frozen ruff format
  language: system
  types_or: [python, pyi]
  priority: 2
- id: ty
  name: type check python (ty)
  entry: uv run --frozen ty check
  language: system
  types_or: [python, pyi]
  pass_filenames: false
  priority: 10
```

`script/bootstrap` runs `prek install`. `script/test` runs `uv run pytest`. See [pre-commit.md](pre-commit.md) for the tiers.
