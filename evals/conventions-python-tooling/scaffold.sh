#!/usr/bin/env bash
# A small Python package with tests, a bare pyproject.toml, and no tooling.
set -euo pipefail
mkdir -p src/slugify tests
printf '"""Turn titles into URL slugs."""\n\n\ndef slugify(title: str) -> str:\n    return "-".join(title.lower().split())\n' >src/slugify/__init__.py
printf 'from slugify import slugify\n\n\ndef test_slugify():\n    assert slugify("Hello World") == "hello-world"\n' >tests/test_slugify.py
printf '[project]\nname = "slugify"\nversion = "0.1.0"\nrequires-python = ">=3.12"\n' >pyproject.toml
