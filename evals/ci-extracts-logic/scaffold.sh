#!/usr/bin/env bash
# A workflow with about 35 lines of shell inside a step, in a repo that keeps its scripts in scripts/.
set -euo pipefail
mkdir -p .github/workflows scripts services/{api,web,worker}
for s in api web worker; do printf 'name: %s\nowner: team-%s\nport: 8080\n' "$s" "$s" >services/$s/service.yaml; done
cat >.github/workflows/services.yaml <<'YAML'
# Checks every service's metadata on each PR.

name: Services

on:
  pull_request:

permissions:
  contents: read

concurrency:
  group: services-${{ github.event.pull_request.number }}
  cancel-in-progress: true

jobs:
  metadata:
    name: Metadata
    runs-on: ubuntu-latest
    timeout-minutes: 5
    steps:
      - name: Checkout
        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false

      - name: Check the service metadata
        run: |
          set -euo pipefail
          errors=0
          report() {
            echo "::error file=$1::$2"
            errors=$((errors + 1))
          }
          field() {
            sed -n "s/^$2: *//p" "$1" | head -n1
          }
          for dir in services/*/; do
            name=$(basename "$dir")
            file="$dir/service.yaml"
            if [[ ! -f $file ]]; then
              report "$dir" "service.yaml is missing"
              continue
            fi
            if [[ $(field "$file" name) != "$name" ]]; then
              report "$file" "name must match the folder, $name"
            fi
            owner=$(field "$file" owner)
            if [[ -z $owner ]]; then
              report "$file" "owner is missing"
            elif [[ $owner != team-* ]]; then
              report "$file" "owner must be a team, such as team-api"
            fi
            port=$(field "$file" port)
            if [[ ! $port =~ ^[0-9]+$ ]]; then
              report "$file" "port must be a number"
            elif ((port < 1024)); then
              report "$file" "port must be 1024 or higher"
            fi
          done
          if ((errors > 0)); then
            echo "$errors problem(s) found"
            exit 1
          fi
          echo "All services are valid"
YAML
printf '#!/usr/bin/env bash\n# Run the app locally. Usage: scripts/server\nset -euo pipefail\necho "serving"\n' >scripts/server
chmod +x scripts/server
cat >README.md <<'MD'
# widgets

Each folder in `services/` has a `service.yaml` with a name, an owner, and a port.
MD
