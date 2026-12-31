# The three workflows

`ci.yaml` is in [the main skill](../SKILL.md#three-workflows). These are the other two, and the script behind `pr.yaml`. Look up each `<sha>` and version. Never copy one from memory.

## `pr.yaml`

```yaml
# Checks the PR's title, which becomes the squash commit, and its description.

name: Pull request

on:
  pull_request:
    # An edit to the title or description runs only this workflow, not CI.
    types: [opened, edited, reopened, synchronize]

permissions:
  contents: read

concurrency:
  group: pr-${{ github.event.pull_request.number }}
  cancel-in-progress: true

jobs:
  description:
    name: Description
    runs-on: ubuntu-latest
    timeout-minutes: 5
    steps:
      - name: Checkout
        uses: actions/checkout@<sha> # v<version>
        with:
          persist-credentials: false

      - name: Install tools from mise.toml
        uses: jdx/mise-action@<sha> # v<version>

      - name: Check the title and description
        env:
          TITLE: ${{ github.event.pull_request.title }}
          BODY: ${{ github.event.pull_request.body }}
        run: script/check-pr
```

The title and description go through `env:`, because anyone can write them. The job fails with an annotation and posts no comment, so it needs no write permission and works on PRs from forks.

`script/check-pr`:

```bash
#!/usr/bin/env bash

# Check a PR's title and description.
# Usage: TITLE=<title> BODY=<body> script/check-pr

set -euo pipefail

title=${TITLE:?set TITLE}
body=${BODY:-}
# A repo with no template has nothing to compare.
template=$(cat .github/pull_request_template.md 2>/dev/null || true)

squash() { tr -d '[:space:]' <<<"$1"; }

fail() {
  echo "::error title=$1::$2"
  exit 1
}

echo "==> Checking the title"
cog verify "$title" || fail "PR title" "Use a Conventional Commit, such as 'fix(api): retry on 502'."

echo "==> Checking the description"
[[ -n $(squash "$body") ]] || fail "PR description" "Say what changes and why."
[[ $(squash "$body") != "$(squash "$template")" ]] || fail "PR description" "Fill in the template."
```

`test/check-pr.bats`, with the helpers from [shell.md](../../conventions/references/shell.md):

```bash
#!/usr/bin/env bats
# script/check-pr: a bad title, an empty description, and an untouched template each fail.

setup() {
  load test_helper/common
  PATH="$BATS_TEST_DIRNAME/../script:$PATH"
  cd "$BATS_TEST_TMPDIR"
  mkdir .github
  printf '## What\n\n## Why\n' >.github/pull_request_template.md
  export TITLE="fix: retry on 502" BODY="The API drops requests under load."
}

teardown() { unstub cog; }

@test "a good title and description pass" {
  stub cog "verify * : true"
  run check-pr
  assert_success
}

@test "a title that isn't a Conventional Commit fails" {
  stub cog "verify * : false"
  run check-pr
  assert_failure
  assert_output --partial "title=PR title"
}

@test "an empty description fails" {
  stub cog "verify * : true"
  BODY="" run check-pr
  assert_failure
  assert_output --partial "Say what changes and why."
}

@test "the untouched template fails, even with GitHub's line endings" {
  stub cog "verify * : true"
  BODY=$'## What\r\n\r\n## Why\r\n' run check-pr
  assert_failure
  assert_output --partial "Fill in the template."
}

@test "a repo with no template passes" {
  stub cog "verify * : true"
  rm .github/pull_request_template.md
  run check-pr
  assert_success
}
```

Require the `Description` check in branch protection, next to the one from `ci.yaml`. In a repo that doesn't use cocogitto, check the title with its own tool, such as commitlint.

The title check alone doesn't protect a release. A merge commit, a rebase merge, or a push to `main` never uses the title, and GitHub fills in a squash commit from the commit message when the PR has only one commit. Check the commits too, and give the user the merge settings to change. Both are in [releases.md](../../conventions/references/releases.md#enforce).

## `release.yaml`

```yaml
# Runs CI on each push to main, then tags and publishes a release when the commits call for one.

name: Release

on:
  push:
    branches: [main]

permissions:
  contents: read

concurrency:
  group: release
  # A release cut off halfway leaves a tag with no artifacts, and every push gets its turn.
  cancel-in-progress: false
  queue: max

jobs:
  ci:
    name: CI
    uses: ./.github/workflows/ci.yaml
    permissions:
      contents: read

  release:
    name: Release
    needs: ci
    runs-on: ubuntu-latest
    timeout-minutes: 15
    environment: release
    permissions:
      # Pushes the tag and creates the GitHub release.
      contents: write
    steps:
      - name: Checkout
        uses: actions/checkout@<sha> # v<version>
        with:
          # The next version comes from every commit since the last tag.
          fetch-depth: 0
          # script/release pushes the tag.
          persist-credentials: true

      - name: Install tools from mise.toml
        uses: jdx/mise-action@<sha> # v<version>
        with:
          # A cache another run wrote could end up in the release.
          cache: false

      - name: Tag and publish
        env:
          GH_TOKEN: ${{ github.token }}
        run: script/release
```

- `script/release` decides whether there's anything to release. See [releases.md](../../conventions/references/releases.md). A repo on semantic-release or GoReleaser keeps it, and calls it from there.
- `queue: max` lets every push take its turn. Without it, a waiting release is dropped when a newer one arrives.
- Ask the user to create the `release` environment, limit it to `main`, and put release secrets in it. Without that setup, the environment protects nothing.
- `GITHUB_TOKEN` can't push a changelog commit to a protected `main`. Use a GitHub App token for that push, or publish the notes only on the GitHub release.
- Add a write permission only for what the release publishes, such as `packages: write` for an image.
