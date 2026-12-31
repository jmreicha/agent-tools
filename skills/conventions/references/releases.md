# Commits and releases

Every commit on the main branch is a [Conventional Commit](https://www.conventionalcommits.org/), and the version follows from them under [Semantic Versioning](https://semver.org/). [Cocogitto](https://docs.cocogitto.io/) (`cog`) checks the messages, bumps the version, tags it, and writes the changelog, so nobody picks a version number by hand.

## Commit messages

```text
<type>(<optional scope>): <summary>

<optional body: why, not what>

<optional footer: BREAKING CHANGE: ..., Refs: #123>
```

| Type                                                        | Release |
| ----------------------------------------------------------- | ------- |
| `feat`                                                      | Minor   |
| `fix`, `perf`                                               | Patch   |
| `!` after the type, or a `BREAKING CHANGE:` footer          | Major   |
| `docs`, `test`, `refactor`, `chore`, `ci`, `build`, `style` | None    |

- Write the summary in the imperative, in all lowercase, with no period: `fix(api): retry on 502`.
- One change per commit. A commit that needs `and` in its summary is two commits.
- With squash merges, the PR title becomes the commit, so the PR title follows the same format.

## Setup

1. Pin the tool in `mise.toml`: `cocogitto = "<version>"`. See [mise.md](mise.md).
2. Add `cog.toml` at the repo root:

```toml
tag_prefix = "v"
# Release only from main, so a stray branch can't cut a version.
branch_whitelist = ["main"]
pre_bump_hooks = ["script/cibuild"]
post_bump_hooks = ["git push", "git push origin {{version_tag}}"]

[changelog]
path = "CHANGELOG.md"
template = "remote"
remote = "github.com"
owner = "<owner>"
repository = "<repo>"
```

3. Tag the commit where the repo adopts the convention, such as `git tag v0.1.0`. `cog check --from-latest-tag` errors when the repo has no tag, and older commits that predate the convention would fail a full `cog check`.

## Enforce

- **Locally:** check each message in the gate, at the `commit-msg` stage. Add `commit-msg` to `default_install_hook_types`, so `prek install` installs that hook too:

```yaml
default_install_hook_types: [pre-commit, commit-msg]
repos:
  - repo: local
    hooks:
      - id: cog-verify
        name: check commit message (cocogitto)
        entry: mise exec cocogitto -- cog verify --file
        language: system
        stages: [commit-msg]
```

- **In CI:** `script/cibuild` runs `cog check --from-latest-tag`, so a commit made with `--no-verify`, or on a machine without the hook, still fails the pipeline. The checkout needs the tags: `fetch-depth: 0` on `actions/checkout`. Copy the check from [the scaffold's cibuild](../../scaffold/files/base/script/cibuild), which skips a repo with no tag yet and fails on a shallow checkout.
- **On the PR title:** `script/check-pr` runs `cog verify`. See `agent-tools:ci`.
- **In the merge settings:** allow only squash merges, and use the PR title as the commit. By default, GitHub uses the commit message instead when a PR has one commit. Changing settings is the user's call, so give them the command:

```bash
gh repo edit <owner>/<repo> --enable-squash-merge --enable-merge-commit=false --enable-rebase-merge=false \
  --squash-merge-commit-message pr-title
```

Without the CI check, a bad commit on `main` fails quietly. `cog bump` ignores it when a good commit is there too, so a breaking change can ship as a minor version.

When a bad commit is already on `main`, every pipeline fails until a tag moves past it. Tag the version it should have been, such as `git tag v1.3.0 && git push origin v1.3.0`, and rerun the release. `main` keeps its history.

Use the pre-commit hook, not `[git_hooks]` in `cog.toml` with `cog install-hook`, so the repo keeps one gate. See [pre-commit.md](pre-commit.md).

## Release

`script/release` runs `cog bump --auto`. It reads the commits since the last tag, picks the next version, runs the `pre_bump_hooks`, commits the changelog, tags, and runs the `post_bump_hooks`. Add the repo's publish step, such as a package upload, as the last `post_bump_hooks` entry.

- Preview the next version with `cog bump --auto --dry-run`.
- When there's nothing to release (only `docs` or `chore` commits), `cog bump` exits without a tag.
- A post-bump hook that fails doesn't roll back. Fix the cause and finish the remaining steps by hand.

To release from CI, run `script/release` in its own job on `main`, gated on the CI job, with `contents: write` for that job only. See [cicd.md](cicd.md).

## Match the repo first

Cocogitto is for new setups. A repo that already releases with another tool keeps it:

```bash
git ls-files | rg '^(\.releaserc.*|release\.config\.[cm]?js)$'; rg --files-with-matches '"semantic-release"' package.json
```

- **semantic-release:** keep it. Commits follow its preset, usually the same Conventional Commits types. `script/release` runs `npx semantic-release`, and `npx semantic-release --dry-run` previews the next version. The gate checks messages with commitlint, never `cog verify`, so cocogitto stays out of the repo. Add it when missing: `@commitlint/cli` and `@commitlint/config-conventional` in `devDependencies`, `commitlint.config.js` extending the config, and a local `commit-msg` hook:

```yaml
- id: commitlint
  name: check commit message (commitlint)
  entry: npx --no -- commitlint --edit
  language: system
  stages: [commit-msg]
```

- **release-please, commitizen, changesets, or goreleaser:** keep it, follow its commit rules, and use its own check.
- **In CI:** a commitlint or commitizen hook doesn't cover CI. It runs at the `commit-msg` stage, and `prek run --all-files` and `pre-commit run --all-files` skip that stage and still pass. Check the PR's commits with the repo's own tool, and set `fetch-depth: 0`. On a PR, `BASE_SHA` is `github.event.pull_request.base.sha` and `HEAD_SHA` is `github.event.pull_request.head.sha`, passed through `env:`.
  - commitlint: `npx --no -- commitlint --from "$BASE_SHA" --to "$HEAD_SHA"`
  - commitizen: add its `commitizen-branch` hook next to `commitizen`, so CI uses the version the repo already pins, and run `prek run commitizen-branch --hook-stage pre-push --from-ref "$BASE_SHA" --to-ref "$HEAD_SHA"`. `pre-commit run` takes the same flags. Without the hook, run `cz check --rev-range "$BASE_SHA..$HEAD_SHA"`.
- Offer once to move to cocogitto, and move only when the user agrees.

A repo with no versioning, such as a dotfiles repo, still gets Conventional Commits, and adds `cog.toml` only when it starts tagging releases.
