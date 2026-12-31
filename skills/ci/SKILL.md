---
name: ci
description: House standard for CI pipelines, mainly GitHub Actions, built around the ways workflows go wrong, such as a PR title that runs as shell code, a skipped job that passes a required check, a mutable action tag, and a cancelled deploy. Pins every action to a commit SHA and checks every workflow with arbitre. Matches the repo's existing pipeline first. Use whenever writing, changing, reviewing, or debugging anything under .github/workflows, a composite action (action.yml), a reusable workflow, a GitLab pipeline, or arbitre, actionlint, or zizmor config, or when setting up CI, required checks, caching, a matrix, workflow permissions, OIDC, or a release or deploy job.
when_to_use: 'Example requests: "also fail the build when a config value is invalid", "add a lint step", "why is this job failing?", "is this workflow change safe?". Load it whenever a request changes what a pipeline checks or runs, even when it never says CI or GitHub Actions.'
version: 0.2.1
tags: [ci, github-actions, security, infrastructure]
---

# CI

Write pipelines that fail when they should, and that an outsider can't steer. A workflow runs code from other people, with your token, on every pull request. The costly bugs don't show in a green run: a check that never ran, or a permission nobody needed.

## Reviewing a change

When asked to review a PR, a branch, or a diff, invoke `agent-tools:review` with the Skill tool first. It grades merge risk and proves each finding. This skill supplies the CI rules it checks against.

## Match the repo first

Read the existing workflows, `.github/arbitre.yaml`, `mise.toml`, `renovate.json`, and the `script/` or `scripts/` folder before you write anything.

- Extend the workflow that owns the trigger. Add a file only for a different trigger or a different set of permissions. New files end in `.yaml`, unless the repo uses `.yml`.
- A pipeline calls the repo's own entry point, such as `script/cibuild`, so CI and people run the same command. Keep the logic in the script. `agent-tools:conventions` owns those scripts.
- When a step holds more than about 30 lines of logic, in `run:` or in `actions/github-script`, move it into a script in `script/` or `scripts/`, and commit a test for it in the same change. The step passes inputs through `env:` and calls the script. Follow [Move long logic into a script](../conventions/references/scripts.md#move-long-logic-into-a-script).
- Keep the job names that branch protection requires. Renaming one blocks every open PR.
- A GitLab repo stays on GitLab. Follow `agent-tools:conventions` for the shape, and the rules here that apply.

## Three workflows

A new repo gets one workflow per job to be done. Each has its own trigger and its own permissions:

| File           | Runs on                                   | Does                                                                   | Writes              |
| -------------- | ----------------------------------------- | ---------------------------------------------------------------------- | ------------------- |
| `ci.yaml`      | Each PR, and when `release.yaml` calls it | Every check, through `script/cibuild`                                  | Nothing             |
| `pr.yaml`      | Each PR, and each edit to its text        | Checks the title, which becomes the squash commit, and the description | Nothing             |
| `release.yaml` | Each push to `main`                       | Calls `ci.yaml`, then releases once it passes                          | The tag and release |

The same `ci.yaml` checks a PR and guards a release, so the two can't drift apart. `pr.yaml` is separate, so fixing a typo in the description doesn't rerun CI. Copy all three, and the PR check script, from [references/workflows.md](references/workflows.md).

- Write only the files the repo needs. With no releases, skip `release.yaml`, and add `push: branches: [main]` to `ci.yaml` in place of `workflow_call`.
- Start with one job that runs `script/cibuild`. When it takes more than about five minutes, split it into **Lint**, **Security**, and **Test** jobs that each call one script, and add a [gate](#gate-on-one-job).

`ci.yaml`:

```yaml
# Runs every check on each PR. release.yaml calls it for each push to main.

name: CI

on:
  pull_request:
  workflow_call:

permissions:
  contents: read

concurrency:
  # One group per PR. On main, one per commit, so a new push never cancels a release's checks.
  group: ci-${{ github.event.pull_request.number || github.sha }}
  cancel-in-progress: true

jobs:
  checks:
    name: Checks
    runs-on: ubuntu-latest
    timeout-minutes: 10
    steps:
      - name: Checkout
        uses: actions/checkout@<sha> # v<version>
        with:
          # script/cibuild checks every commit message since the last tag.
          fetch-depth: 0
          persist-credentials: false

      - name: Install tools from mise.toml
        uses: jdx/mise-action@<sha> # v<version>

      - name: Run the gate and tests
        run: script/cibuild
```

In a repo that doesn't check commits in CI, leave out `fetch-depth`.

Set `timeout-minutes` to about twice the normal run. The default is six hours.

## Lay out workflows in blocks

Read [the house YAML layout](../conventions/references/yaml.md) before you write or edit a workflow. On top of it:

- Put a blank line between root keys, between jobs, and between steps. Keep the keys inside one step together.
- Give every workflow, job, and step a `name`, including each `uses:` step and each job that calls another workflow. Write it in sentence case, starting with a verb where it does something: `Install tools from mise.toml`, not `Install Tools From mise.toml` or `install tools`. Names of tools keep their own case. A matrix job names its values: `Test (${{ matrix.os }})`.
- In a long workflow, group the jobs under `###` headings, such as `### Checks` and `### Release`, indented like the jobs. Never put one between steps, because each step has a `name`.
- Order a job's keys as `name`, `needs`, `if`, `runs-on`, `timeout-minutes`, `permissions`, `strategy`, `env`, `steps`. In a step, `name` comes first and `run` comes last.
- A pinned action's version is a value lookup, so it goes at the end of the line. A reason goes on its own line above the key: why a job needs a write permission, or why `fetch-depth` is `0`.

## Pin every action to a commit SHA

A tag can be moved to other code after you review it. A full commit SHA can't.

- Pin every `uses:` that leaves the repo, including GitHub's own actions and reusable workflows, as `owner/repo@<40-character sha> # v7.0.1`. Local ones (`./.github/...`) need no pin.
- Never write a SHA from memory. Look it up with `gh api repos/<owner>/<repo>/commits/<tag> --jq .sha`, or let `arbitre update --freeze --pin-only --diff` propose it, and `--apply` write it. Without network access, leave `<sha>` as a placeholder and tell the user.
- Pin the tools a job installs too, in `mise.toml`. Never pipe a download from a moving URL into a shell.
- Renovate moves the pins. See [renovate.md](../conventions/references/renovate.md).

## Ways CI goes wrong

| Failure                 | Rule                                                                                                                                                                                                                                                                                                                                               |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Script injection        | `${{ }}` is pasted into a `run:` script before the shell starts, so a PR title, branch name, or commit message can run as code. Pass it through `env:` and quote `"$TITLE"`.                                                                                                                                                                       |
| Privileged trigger      | `pull_request_target` and `workflow_run` run with secrets and a write token. Never check out or run a PR's code in one. Follow [references/security.md](references/security.md).                                                                                                                                                                   |
| Skipped check passes    | A job skipped by `if:`, or because a job it `needs` failed, reports success to branch protection. Require one gate job that checks every result. See [Gate on one job](#gate-on-one-job).                                                                                                                                                          |
| Required check hangs    | A workflow skipped by `paths:` or a branch filter leaves its required check pending, and the PR can never merge. Filter inside the workflow, and let the gate job always run.                                                                                                                                                                      |
| Half-finished deploy    | Never set `cancel-in-progress: true` on a deploy or release. A waiting run is still replaced by a newer one, so add `queue: max` when every run must happen.                                                                                                                                                                                       |
| Next workflow silent    | A push or tag made with `GITHUB_TOKEN` starts no `push` workflow. Release in the same workflow, call the next one with `workflow_dispatch`, or use a GitHub App token.                                                                                                                                                                             |
| Hidden failure          | `continue-on-error`, `\|\| true`, and a pipe without `pipefail` turn red into green. Without `shell: bash`, a `run:` step has no `pipefail`.                                                                                                                                                                                                       |
| Commit check never runs | commitlint, commitizen, and `cog verify` hooks run at the `commit-msg` stage, which `--all-files` skips, so CI passes on a bad commit and the release breaks. When a repo has one of these hooks, add a CI step that checks the PR's commit range. Get the command from [releases.md](../conventions/references/releases.md#match-the-repo-first). |
| Poisoned or stale cache | Key a cache on the lockfile that decides its content. Don't restore a cache in a release job, because a less trusted run may have written it.                                                                                                                                                                                                      |

## Gate on one job

Make branch protection require this job only, so adding or renaming other jobs never touches the settings:

```yaml
# Branch protection requires this job by name.
gate:
  name: Gate
  needs: [test, scan]
  # Without this, a failed job would skip the gate, and a skipped check counts as passed.
  if: always()
  runs-on: ubuntu-latest
  timeout-minutes: 5
  steps:
    - name: Check that every job succeeded
      env:
        NEEDS: ${{ toJSON(needs) }}
      run: jq -e 'all(.[]; .result == "success")' <<<"$NEEDS"
```

A job that is skipped on purpose needs its own rule, such as accepting `skipped` for that job by name.

## Least privilege

- Start each workflow with `permissions: contents: read`, and add a write permission only on the job that uses it. Setting any permission turns every unlisted one off.
- Use OIDC (`id-token: write`) for cloud access, never a stored cloud key.
- Give a secret to the one step that needs it, through `env:`. Put deploy secrets in an environment that needs approval.

Read [references/security.md](references/security.md) before you touch a trigger, a permission, a secret, or anything that handles input from a fork.

## Check

[arbitre](https://arbitre.jdx.dev) lints workflows and runs the security checks. It covers `actionlint` and `zizmor`, so don't add either one next to it. A repo that already uses them keeps them until the user agrees to switch.

1. Run `arbitre`, and fix what it reports. `arbitre --diff` previews the safe fixes, `arbitre --fix` applies them, and `arbitre --explain <rule>` says why a rule exists. Without it installed, say so. Don't install it yourself.
2. Silence a finding only with a reason: `# arbitre ignore=<rule>` on the line above it, and the reason in the comment before that. Never lower the profile to get a pass.
3. Run the script the workflow calls. Use `arbitre run <workflow>` when the change is in the jobs, matrix, or expressions. It doesn't prove the workflow passes on GitHub.
4. Prove that a new or changed check can fail: run it on input it must reject.

To add it to a repo, pin `"github:jdx/arbitre"` in `mise.toml`, and run it from the local gate, so CI gets it through `script/cibuild`. arbitre v3 publishes no pre-commit hook of its own:

```yaml
- id: arbitre
  name: lint github actions files (arbitre)
  entry: mise exec github:jdx/arbitre -- arbitre
  language: system
  files: ^(\.github/workflows/.*\.ya?ml|\.github/dependabot\.ya?ml|(.*/)?action\.ya?ml)$
  priority: 10
```

## Leave the settings to a human

Don't change branch protection, repo secrets, environments, or Actions settings, and don't trigger a deploy or release workflow. Tell the user what to set.

## Report

- What runs, on which trigger, and with which write permissions.
- The arbitre result, or that it didn't run and why, and every finding you silenced.
- What only a real run can prove, such as OIDC access or a required check.
- What the user must set, such as the required check's exact name.
