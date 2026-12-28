# Shell script tests

The house tests shell scripts with [bats](https://bats-core.readthedocs.io) and four helpers: bats-support, bats-assert, bats-file, and bats-mock. A repo already on another shell test tool, such as shellspec or shunit2, keeps it.

## Where tests live

- An existing `tests/` dir is the test dir. Otherwise use `test/` at the repo root.
- One file per script: `test/<script-name>.bats`.
- Shared setup goes in `test/test_helper/common.bash`.

## Install

Pin bats and all four helpers in `mise.toml`, even when today's scripts need no stubs, because the shared loader loads every one. The helpers are plain bash with no release assets, so point mise at each tag's source archive:

```toml
[tools]
bats = "1.13.0"

[tools."github:bats-core/bats-support"]
version = "0.3.0"
platforms.macos-arm64.url = "https://github.com/bats-core/bats-support/archive/refs/tags/v{{ version }}.tar.gz"
platforms.linux-x64.url = "https://github.com/bats-core/bats-support/archive/refs/tags/v{{ version }}.tar.gz"

[tools."github:bats-core/bats-assert"]
version = "2.2.4"
platforms.macos-arm64.url = "https://github.com/bats-core/bats-assert/archive/refs/tags/v{{ version }}.tar.gz"
platforms.linux-x64.url = "https://github.com/bats-core/bats-assert/archive/refs/tags/v{{ version }}.tar.gz"

[tools."github:bats-core/bats-file"]
version = "0.4.0"
platforms.macos-arm64.url = "https://github.com/bats-core/bats-file/archive/refs/tags/v{{ version }}.tar.gz"
platforms.linux-x64.url = "https://github.com/bats-core/bats-file/archive/refs/tags/v{{ version }}.tar.gz"

[tools."github:jasonkarns/bats-mock"]
version = "1.2.5"
platforms.macos-arm64.url = "https://github.com/jasonkarns/bats-mock/archive/refs/tags/v{{ version }}.tar.gz"
platforms.linux-x64.url = "https://github.com/jasonkarns/bats-mock/archive/refs/tags/v{{ version }}.tar.gz"
```

Add a `url` line for every other platform the repo runs on, such as `linux-arm64`.

Without mise, install them another way and put them on `BATS_LIB_PATH`:

- Homebrew: `brew install bats-core bats-core/bats-core/bats-support bats-core/bats-core/bats-assert bats-core/bats-core/bats-file`, then `BATS_LIB_PATH=$(brew --prefix)/lib`. bats-mock isn't in that tap; use npm's `bats-mock`.
- Don't use npm's `bats-file` or `bats-support`. The first is a removed-package placeholder and the second an old fork.

## Load the helpers

`test/test_helper/common.bash` loads from mise when it can, and falls back to `BATS_LIB_PATH`:

```bash
# Loads the bats helpers from mise, else from BATS_LIB_PATH (Homebrew, npm, CI image).
lib() {
  local name=$1 repo=$2 entry=${3:-load} dir
  if command -v mise >/dev/null && dir=$(mise where "github:$repo" 2>/dev/null); then
    load "$dir/$entry"
  else
    bats_load_library "$name/$entry"
  fi
}
lib bats-support bats-core/bats-support
lib bats-assert bats-core/bats-assert
lib bats-file bats-core/bats-file
lib bats-mock jasonkarns/bats-mock stub
```

Each test file loads it in `setup`:

```bash
setup() {
  load test_helper/common
  PATH="$BATS_TEST_DIRNAME/../script:$PATH"
}

@test "keeps the newest five logs" {
  run rotate-logs "$BATS_TEST_TMPDIR" 5
  assert_success
}
```

## Rules

- Use `run`, then `assert_success`, `assert_failure`, `assert_output`, or `assert_line`. Don't test `$?` or `[ ]` by hand.
- Use `$BATS_TEST_TMPDIR` for files, and bats-file asserts to check them.
- Stub external commands, such as `aws` or `kubectl`, with bats-mock's `stub`, and `unstub` in `teardown`, so tests never reach a real system. When a stub outgrows bats-mock, write it by hand, as in [Stub a CLI by hand](#stub-a-cli-by-hand).
- `script/test` runs `bats test/`, or `bats tests/`.

## Stub a CLI by hand

bats-mock expects calls in a fixed order. When a script makes many calls in an order the test doesn't care about, or the test needs a scenario switch, write a stub script instead. Put it in `test/stubs/<command>`, and put that folder first on `PATH` in `setup`.

```bash
#!/usr/bin/env bash

# Test stub: records every call, and STUB_* variables pick the scenario.

echo "kubectl $*" >>"$CALLS"
case "$*" in
  *"get secret"*) [[ " ${STUB_EXISTING_SECRETS:-} " == *" $3 "* ]] ;;
  *"apply -f -"*) cat >>"$APPLIED" ;;
  *) exit 0 ;;
esac
```

- Append every call to `$CALLS`, and assert on that file: what ran, with which arguments, and what never ran.
- Steer each scenario with a `STUB_*` variable that the test sets, such as a resource that already exists or a rollout that fails. One stub then serves every test.
- Pass a call that changes nothing through to the real binary, such as `helm template`, with `exec "$REAL_HELM" "$@"`. The test then checks real output, not a canned copy.
- Capture what the script would send, such as manifests on stdin or a values file, so the test asserts on content.
- Return a fixed placeholder for a secret, such as `ADMIN-PW-VALUE`, and assert that the placeholder never shows up in output or logs.
