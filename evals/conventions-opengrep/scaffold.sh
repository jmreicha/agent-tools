#!/usr/bin/env bash
# A small Python app with mise, a prek gate, and script/cibuild, and no security scan.
set -euo pipefail
mkdir -p src/app script
printf 'import subprocess\n\n\ndef run(cmd: str) -> str:\n    return subprocess.run(cmd, shell=True, capture_output=True, text=True).stdout\n' >src/app/__init__.py
printf '[tools]\nprek = "0.2.25"\nuv = "0.9.5"\n' >mise.toml
cat >.pre-commit-config.yaml <<'YAML'
# Tiers: 0-9 fixers, 10 checks, 20 fast tests, 30+ manual.
repos:
  - repo: local
    hooks:
      - id: ruff-check
        name: lint python (ruff)
        entry: uv run --frozen ruff check --fix
        language: system
        types_or: [python, pyi]
        priority: 1
YAML
printf '#!/usr/bin/env bash\n# Everything CI must prove.\nset -euo pipefail\nprek run --all-files\nuv run pytest\n' >script/cibuild
chmod +x script/cibuild
