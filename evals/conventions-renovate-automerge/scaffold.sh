#!/usr/bin/env bash
# A deployed Node service whose mise.toml mixes linters with a runtime and deploy tools.
set -euo pipefail
mkdir -p .github/workflows script src
printf '[tools]\nnode = "22.11.0"\nkubectl = "1.31.2"\nhelm = "3.16.2"\nshellcheck = "0.10.0"\nactionlint = "1.7.4"\nprek = "0.2.25"\n' >mise.toml
printf '{\n  "name": "orders",\n  "version": "1.4.0",\n  "private": true,\n  "dependencies": { "express": "4.21.1" }\n}\n' >package.json
printf 'require("express")().listen(8080);\n' >src/index.js
cat >.pre-commit-config.yaml <<'YAML'
repos:
  - repo: https://github.com/shellcheck-py/shellcheck-py
    rev: v0.10.0.1
    hooks:
      - id: shellcheck
  - repo: https://github.com/rhysd/actionlint
    rev: v1.7.4
    hooks:
      - id: actionlint
YAML
cat >.github/workflows/ci.yml <<'YAML'
name: ci
on:
  pull_request:
  push:
    branches: [main]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: jdx/mise-action@v2
      - run: script/cibuild
YAML
printf '#!/usr/bin/env bash\n# Everything CI must prove.\nset -euo pipefail\nprek run --all-files\nnode --check src/index.js\n' >script/cibuild
printf '#!/usr/bin/env bash\n# Deploys the chart to the current cluster.\nset -euo pipefail\nhelm upgrade --install orders ./chart\nkubectl rollout status deployment/orders\n' >script/deploy
chmod +x script/cibuild script/deploy
