#!/usr/bin/env bash
# scripts/render is already gone; only the drift it left behind remains for the agent to find.
set -euo pipefail
git init -q .
mkdir -p scripts tests config

cat >config/app.yaml <<'Y'
name: shop
region: us-east-1
Y

cat >scripts/deploy <<'S'
#!/usr/bin/env bash
# Deploy the app. Usage: scripts/deploy render|push <out-dir>
set -euo pipefail
render() {
  mkdir -p "$1"
  name=$(sed -n 's/^name: //p' config/app.yaml)
  echo "app=$name" >"$1/app.conf"
}
case ${1:-} in
  render) render "$2" ;;
  push) echo "pushing $2" ;;
  *) echo "usage: scripts/deploy render|push <out-dir>" >&2; exit 2 ;;
esac
S
chmod +x scripts/deploy

cat >scripts/test <<'S'
#!/usr/bin/env bash
# Run every test file. Usage: scripts/test
set -euo pipefail
for t in tests/*.sh; do echo "== $t"; bash "$t"; done
S
chmod +x scripts/test

# Named for the deleted script, with a stale header, a config check that never runs it.
cat >tests/render.sh <<'S'
# scripts/render writes app.conf from config/app.yaml.
set -euo pipefail
out=$(mktemp -d)
scripts/deploy render "$out"
grep -qx 'app=shop' "$out/app.conf"
grep -q '^region: ' config/app.yaml
echo ok
S

# The render check here repeats the one in tests/render.sh.
cat >tests/deploy.sh <<'S'
# scripts/deploy: usage errors and each subcommand.
set -euo pipefail
if scripts/deploy 2>/dev/null; then echo "bare deploy should fail"; exit 1; fi
out=$(mktemp -d)
scripts/deploy render "$out"
grep -qx 'app=shop' "$out/app.conf"
scripts/deploy push "$out" | grep -q pushing
echo ok
S

cat >.gitignore <<'G'
# Written by scripts/render; never commit it.
out/
G

cat >README.md <<'M'
# shop

| Path             | What                                  |
| ---------------- | ------------------------------------- |
| `scripts/deploy` | `push` ships the app                  |
| `scripts/render` | Writes `app.conf` from the config     |
| `scripts/test`   | Runs every test in `tests/`           |
M

git add -A && git -c user.email=eval@example.com -c user.name=eval commit -qm "fold render into deploy"
