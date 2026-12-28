# Entry points

The scripts-to-rule-them-all pattern: every way to run, build, test, or ship the repo lives in `script/` as a thin executable named for its verb. One command per task. Humans, agents, and CI run the same command, so an answer that works locally works in the pipeline, and the README documents one line instead of ten steps.

## No build systems

Entry points are shell scripts. The house never introduces a `Makefile`, `Taskfile`, `justfile`, or mise tasks, and doesn't extend one that already exists.

- Shell runs anywhere the repo runs, and a script reads top to bottom. A build system is another syntax with its own quirks: Make's tabs, Taskfile's YAML, and the expression syntax in `just`.
- Every build system calls shell commands eventually. Skip the middle layer.
- A repo already on `make`, `just`, or mise tasks keeps its system: never run a second one alongside it. Propose migrating its targets into `script/` verbs, and migrate only when the user agrees.

## Verbs

| Verb      | Job                                                                         |
| --------- | --------------------------------------------------------------------------- |
| bootstrap | Install dependencies and tool versions. Ends at a repo that builds.         |
| setup     | Prepare local state after bootstrap: seed data, config, env. Safe to rerun. |
| test      | Run the test suite. The command CI runs, nothing shorter.                   |
| server    | Run the app locally, on the dev port.                                       |
| console   | Drop into a REPL or shell with the app's context loaded.                    |
| cibuild   | Everything CI must prove: test, lint, build. Composes the other verbs.      |
| release   | Cut a version: bump, tag, artifact.                                         |

Drop the verbs the repo doesn't need. A library has `bootstrap` and `test`, and needs no `server`.

## Rules

- One job per verb. A verb that needs a flag for a second job is two verbs.
- Thin. A verb composes the real commands and implements no logic. When a verb grows logic, move it into the product, such as a CLI subcommand or a lib function, or into its own tested script, and let the verb call it.
- Executable, with a shebang. In Bash, `set -euo pipefail`, and echo each step before it runs, so a failure names the step it died in.
- Open every shell script with the shebang, header, `set` line, and global variables, with a blank line after each. See [Lay out a shell script](../../comments/SKILL.md#lay-out-a-shell-script).
- Write it in the repo's stack, whatever that is. The calling convention is what stays fixed: `script/<verb>` from the repo root.
- Add a verb when a command is about to be documented twice, in the README, CI, or a done check. Then point every copy at the verb.

A short `script/test` is enough to show the shape:

```bash
#!/usr/bin/env bash

# Run the test suite.
# Usage: script/test

set -euo pipefail

pytest -q
```

## Bootstrap and setup

A fresh clone runs one command and ends ready to work. Both verbs are safe to rerun, and each step echoes before it runs.

- `script/bootstrap` installs, in this order: `mise install` for the pinned tools, then `prek install --prepare-hooks` through mise, so the first commit doesn't stall building hook environments, then the package manager, such as `uv sync`. Without mise, it fails and prints <https://mise.jdx.dev>.
- `script/setup` prepares local state, and checks access the repo needs but can't install. A missing secret store sign-in warns and exits 0, because only the commands that read secrets need it. For 1Password, read the vault the repo uses, `op vault get "$OP_VAULT"`. `op whoami` reports no session under the desktop app's CLI integration, even when `op read` works.
- When the repo already uses `bootstrap` for something else, such as bringing up a cluster, put the install steps in `setup` and keep the existing verb.
- Test each with bats, with `mise`, `prek`, and `op` stubbed, per [shell.md](shell.md): tools install before hooks, a failed sign-in check still exits 0, and a missing mise fails.
- The README's first step after cloning names the verb, and drops any `prek install` or `mise install` line it carried.

```bash
#!/usr/bin/env bash

# Install the pinned tools and git hooks. Safe to rerun.
# Usage: script/bootstrap

set -euo pipefail

cd "$(dirname "$0")/.."

command -v mise >/dev/null || { echo "bootstrap: install mise from https://mise.jdx.dev" >&2; exit 1; }
echo "Installing the tools mise.toml pins..."
mise install
echo "Installing the git hooks and their environments..."
mise exec prek -- prek install --prepare-hooks
```

## Maintenance scripts

Scripts that keep the repo itself running, and aren't entry points for the product, also live in `script/`, named for what they do: `gen-docs.py`, `check-layout.py`. A script that carries logic gets a test in the same change. A Python script gets a `test_<name>` companion beside it. A shell script gets a bats test in `test/`, per [shell.md](shell.md). Run the test when you change the script.

## Move long logic into a script

Logic embedded in another file, such as a workflow step, a hook's `entry`, a Dockerfile `RUN`, or a task runner target, can't be run or tested on its own. As a rule of thumb, once it passes about 30 lines of code, move it into a script in the repo's `script/` or `scripts/` folder, and test it. Move it sooner when it has branches worth testing, or when a second place needs it.

- Leave one line behind that calls the script. Put the tool that embeds it in charge of nothing but the inputs.
- Take input through arguments or environment variables, not through the caller's own syntax, so the script runs the same on a laptop.
- Write the test in the same change, and commit it. Cover each rule the script enforces, with one input that passes and one that fails. A command you ran once to check it isn't a test.
- Make `script/test` run it, so CI does too. Without a `script/test`, add the test to the command CI already runs.
- When you add to logic that's already over the line, move it first with its behavior unchanged, then add the new part. When you only pass by, tell the user and leave it.
- Past a few hundred lines, or once it needs data structures, write it in the repo's main language instead of shell.

## What calling them looks like

- The README documents verbs, not the commands inside them: getting started is `script/bootstrap` then `script/server`.
- Done checks quote the verb, `script/test` exits 0, so the check survives a tool change.
- CI runs `script/cibuild`. See [cicd.md](cicd.md).
- `script/bootstrap` runs `mise install` first when the repo pins tools. See [mise.md](mise.md).

## What doesn't belong in script/

Product code (`src/`), libraries, one off migrations, and documents. If a caller needs the logic inside a script, the logic belongs in the product, with the script as its thin caller.
