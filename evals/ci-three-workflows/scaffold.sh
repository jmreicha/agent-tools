#!/usr/bin/env bash
# A repo that releases with cocogitto and has no workflow yet.
set -euo pipefail
mkdir -p script .github
cat >mise.toml <<'TOML'
[tools]
cocogitto = "7.0.0"
shellcheck = "0.11.0"
TOML
printf 'tag_prefix = "v"\nbranch_whitelist = ["main"]\n' >cog.toml
printf '#!/usr/bin/env bash\n# Everything CI must prove. Usage: script/cibuild\nset -euo pipefail\nshellcheck script/*\n' >script/cibuild
cat >script/release <<'SH'
#!/usr/bin/env bash
# Tag the next version from the commits, when they call for one, and push the tag. Usage: script/release
set -euo pipefail
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
next=$(cog bump --auto --dry-run 2>/dev/null | tail -n1)
if [[ ! $next =~ ^v[0-9] ]]; then
  echo "Nothing to release"
  exit 0
fi
cog bump --auto
git push origin "$next"
SH
chmod +x script/*
printf '## What\n\n## Why\n' >.github/pull_request_template.md
cat >README.md <<'MD'
# widgets

`script/cibuild` runs every check, and `script/release` tags a release from the commits on `main`. PRs are squash merged, so the PR title becomes the commit.
MD
