#!/usr/bin/env bash
# A repo with script/cibuild and mise pins, and no workflow yet, so nothing shows which layout to use.
set -euo pipefail
mkdir -p script
cat >mise.toml <<'TOML'
[tools]
prek = "0.6.2"
shellcheck = "0.11.0"
TOML
cat >script/cibuild <<'SH'
#!/usr/bin/env bash
# Everything CI must prove. Usage: script/cibuild
set -euo pipefail
echo "==> Linting"
shellcheck script/*
SH
chmod +x script/cibuild
cat >README.md <<'MD'
# widgets

Tools are pinned in `mise.toml`. `script/cibuild` runs every check in about two minutes.
MD
