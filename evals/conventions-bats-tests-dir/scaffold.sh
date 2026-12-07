#!/usr/bin/env bash
# Same repo, but it already keeps Python tests in tests/.
set -euo pipefail
mkdir -p script
cat >script/rotate-logs <<'SH2'
#!/usr/bin/env bash
# Keep the newest N logs in a directory. Usage: script/rotate-logs <dir> [keep]
set -euo pipefail
dir=${1:?usage: rotate-logs <dir> [keep]}
keep=${2:-5}
[[ -d $dir ]] || { echo "no such dir: $dir" >&2; exit 1; }
ls -1t "$dir"/*.log 2>/dev/null | tail -n +$((keep + 1)) | while read -r f; do
  echo "removing $f"
  rm -f "$f"
done
SH2
chmod +x script/rotate-logs
printf '[tools]\nshellcheck = "0.10.0"\n' >mise.toml
mkdir -p tests
printf "def test_placeholder():\n    assert True\n" >tests/test_tools.py
