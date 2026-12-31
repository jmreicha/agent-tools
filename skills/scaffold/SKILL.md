---
name: scaffold
description: Sets up the standard files a repo should have for its type (Go, Python, Terraform, Kubernetes and Helm, or none of these), such as script/bootstrap and script/setup, mise.toml, the pre-commit gate, linter configs, Renovate, CI, cocogitto releases, ADRs, .editorconfig, and AGENTS.md, and audits an existing repo for the ones it lacks. Copies real files with common-repo and never overwrites what the repo already has. Use when creating or bootstrapping a repo or a Terraform module, when asked to scaffold, standardize, or bring a repo up to house standards, when asked which standard files or tools a repo is missing, when setting up or changing .common-repo.yaml, or when invoked as /scaffold.
---

# Scaffold

Give a repo the house files by copying them, not by writing them again. The files live in [files/](files/), and `common-repo` copies them. `agent-tools:conventions` owns the reasons behind each one.

## What a repo gets

Every repo gets [files/base/](files/base/). Its type adds a second folder on top, which replaces base's file of the same name:

| Type                                                                 | Adds                                                                                                                                                                                                       |
| -------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Every repo                                                           | `script/` (`bootstrap`, `setup`, `cibuild`, `check-pr`, `release`), `mise.toml`, the commit gate, CI, `cog.toml`, Renovate, `AGENTS.md`, `adrs.toml` for ADRs in `docs/adr`, `.editorconfig`, `.gitignore` |
| [Go files](files/go/)                                                | `.golangci.yaml`, `script/test`, and hooks for golangci-lint, `go mod tidy`, and govulncheck                                                                                                               |
| [Go service files](files/go-service/), after Go                      | `Dockerfile`, `.dockerignore`, and a workflow that publishes the image to GHCR                                                                                                                             |
| [Python files](files/python/)                                        | `script/test`, and hooks for ruff, ty, and `uv.lock`                                                                                                                                                       |
| [Terraform files](files/terraform/)                                  | `.terraform-docs.yml`, `.tflint.hcl`, `.terraform-version`, `script/test`, and hooks for `terraform fmt`, terraform-docs, tflint, and trivy                                                                |
| [Kubernetes files](files/kubernetes/), for Helm charts and Kustomize | `script/render`, `script/check-render`, `script/verify-api`, `script/test`, `.regal.yaml`, and hooks for `helm lint`, helm-unittest, kubeconform, pluto, trivy, conftest, and regal                        |

`.editorconfig` is shared: every apply copies it whole, and a local edit is drift. Everything else is seeded: added when missing, then the repo owns it.

Never use common-repo's merge operators (`yaml`, `toml`, `json`) on a file people edit. A merge that changes anything deletes every comment, reformats the file, and puts back the older version pins Renovate already bumped. When a repo's own file lacks something, edit that file by hand.

## Steps

1. **List what the repo has.** `git ls-files`, plus its type and how it runs, tests, and releases. Read `.common-repo.yaml` when it has one, and keep its entries.

2. **Find the equivalents.** For each file in [files/](files/), check whether the repo already answers that need under another name:

   | House file                                   | Also counts                                                                                                                                         |
   | -------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
   | `renovate.json`                              | `.github/renovate.json`, `renovate.json5`, `.github/dependabot.yml`                                                                                 |
   | `script/test`, `script/cibuild`              | A Taskfile, `Makefile`, `justfile`, or mise task that does the same                                                                                 |
   | `cog.toml`, `script/release`, `release.yaml` | semantic-release, release-please, changesets, or GoReleaser releasing from CI                                                                       |
   | `script/check-pr`, `pr.yaml`                 | Another check of PR titles or commit messages that runs in CI. A commitlint or commitizen hook alone is a gap, because it runs only at `commit-msg` |
   | `.github/workflows/ci.yaml`                  | Any workflow that runs on pull requests, `.gitlab-ci.yml`                                                                                           |
   | `mise.toml`                                  | `.mise.toml`, `.tool-versions`                                                                                                                      |
   | `AGENTS.md`                                  | `CLAUDE.md`                                                                                                                                         |
   | `adrs.toml`                                  | An `.adr-dir` file, or a folder of ADRs in another place or format                                                                                  |
   | A linter config                              | The same tool's config under another name                                                                                                           |
   | `.rumdl.toml`                                | A `markdownlint` config, or Prettier on Markdown                                                                                                    |

   When `.common-repo.yaml` already pulls from the `common-repo` org (`semantic-release`, `conventional-commits`, `pre-commit`, `mise`, `renovate`, or `scripts-to-rule-them-all`), those repos own the files they write. Keep them, and exclude the house files that do the same job. With `script/.harness`, `script/bootstrap` and `script/setup` are already there, so new steps go in as drop-ins, such as `script/.bootstrap/20-go.sh`.

   Otherwise, `script/bootstrap` and `script/setup` have no equivalent: every repo gets both. When the repo keeps its scripts in `scripts/`, rename them into it. When it has a task that installs things, `script/bootstrap` calls that task. When `bootstrap` already means something else there, such as bringing up a cluster, keep it and put the install steps in `setup`.

3. **Write `.common-repo.yaml`** with an `exclude` for every file that has an equivalent, so the repo never ends up with two of anything. Exclude a shared file too when the repo's own version differs for a reason:

   ```yaml
   # Standard files from agent-tools. `common-repo diff` shows drift, and `common-repo apply` syncs.

   - repo:
       url: https://github.com/jmreicha/agent-tools
       ref: main
       path: skills/scaffold/files/base
       with:
         # Taskfile.yml runs this repo's checks.
         - exclude: ["script/cibuild"]

   # After base, so its files win.
   - repo:
       url: https://github.com/jmreicha/agent-tools
       ref: main
       path: skills/scaffold/files/go
   ```

   A repo of two types lists both, then gets the hooks and tools the second one replaced added by hand.

   agent-tools has no tags, and common-repo can't pin a commit, so repos follow `main`. That's one more reason to keep the shared list short.

4. **Show the plan, then stop.** Run `common-repo diff`, and give the user one table: added, replaced, left out and why, and gaps inside files the repo keeps, such as a gate that scans for no secrets. Apply after they agree.

5. **Apply.** `common-repo apply`, then `git status --short`. It must list only the files in the plan.

6. **Fill in what a copy can't know:**
   - `AGENTS.md`: replace the comments with facts from the repo, or delete the section.
   - `docs/adr/`: `adrs` needs the folder to exist, so run `mkdir -p docs/adr`, then `mise exec -- adrs new -t system "Record architecture decisions with adrs"`, fill it in, and delete the optional sections it leaves empty. In a new repo, also write one for each choice already made, such as the language or where it runs.
   - `mise.toml`: add the CLIs the repo can't build without.
   - `.env.example`: list the variables the repo reads, without values. `script/setup` copies it to `.env`.
   - **Go:** `go mod init` when there's no `go.mod`.
   - **Python:** with no `pyproject.toml`, `uv init --bare`, then `uv add --dev pytest ruff ty`, and the tool config from `agent-tools:conventions`.
   - **Terraform:** swap the `aws` plugin in `.tflint.hcl` for the repo's provider. In a repo that is one module, drop the `recursive` block from `.terraform-docs.yml`. In one that applies Terraform, commit the lock files. Put the `BEGIN_TF_DOCS` markers in each module's README.
   - **Go service:** set `MAIN` in the `Dockerfile` to the package to build. Private modules need `GOPRIVATE` and a token passed as a build secret, never as a build argument.
   - **Kubernetes:** set `KUBERNETES_VERSION` in `mise.toml` to the clusters' version. Match `helm` and `kustomize` to what Argo CD or Flux bundles. Give each chart one values file per setup worth checking in its `ci/` folder, because only what renders gets checked. Pin chart dependencies to exact versions.
   - Gaps the user agreed to close in a file the repo keeps: edit it in its own style.

7. **Check.** On a new repo, run `script/setup`, `git add --all`, and `script/cibuild`. The first run may reformat files, so stage them and see the second run exit 0. On an existing one, run the repo's own gate on every file. Then `common-repo diff` must report no changes.

## Update a repo later

Run `common-repo cache clean --all --yes` first, because a cached `main` can be old. Then `common-repo diff` shows drift in the shared files. A seeded file never updates itself, so compare it with [files/](files/) by eye, and propose only the differences worth having.

## Change the standard

Edit [files/](files/), not one repo's copy.

- A type's `.pre-commit-config.yaml`, `mise.toml`, and `.gitignore` start with base's text, word for word, and add to the end. Change base first, then copy the change into each type. `script/test_skills.py` fails when they differ.
- Make a file shared only when every repo can take it word for word: no version pins, no names, nothing a repo would add to.
- Prove the change on an empty repo, for each type you touched:

```bash
mkdir <scratch-dir> && cd <scratch-dir> && git init
printf -- '- repo: { url: %s }\n' <this skill dir>/files/base <this skill dir>/files/<type> >.common-repo.yaml
common-repo apply && script/setup && git add --all && script/cibuild
```

## Report

The files added, replaced, and left out with the reason, the gaps the user declined, the check output, and what a human must set, such as installing the Renovate app, requiring the **Checks** and **Description** jobs on `main`, and the merge settings: only squash merges, with the PR title as the commit message. Give them the `gh repo edit` command from [releases.md](../conventions/references/releases.md#enforce).
