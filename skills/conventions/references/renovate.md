# Dependency updates

`renovate.json` at the repo root is the one mechanism that keeps every pin fresh: package manifests, GitHub Action digests, pre-commit hook revs, and the tools in `mise.toml`. Pin everything, let the bot bump.

## Base config

```json
{
  "$schema": "https://docs.renovatebot.com/renovate-schema.json",
  "extends": ["config:recommended", "helpers:pinGitHubActionDigests"],
  "labels": ["dependencies"],
  "minimumReleaseAge": "14 days",
  "prConcurrentLimit": 5,
  "recreateWhen": "always",
  "vulnerabilityAlerts": { "labels": ["security"] },
  "pre-commit": { "enabled": true }
}
```

## Rules

- Wait for a release to prove stable: `minimumReleaseAge` holds minor and patch updates. Digest and pin updates skip the wait, because a digest points at a ref that already shipped.
- Automerge only what can break a dev machine or a CI run and nothing else, and only once every check passes. See [Automerge](#automerge).
- Updates a human must gate, such as versions that trigger heavy integration runs, get `automerge: false` and their own group.
- One update mechanism. A repo on Dependabot keeps Dependabot. Never both: they race and double the PR noise.
- The built in managers read `mise.toml`, `.terraform-version`, `.terragrunt-version`, `.pre-commit-config.yaml` hook revs, and the package manifests. `.opentofu-version` has no manager and gets a `customManagers` entry with `datasource=github-releases` and `depName=opentofu/opentofu`. A version pinned inline in a script gets a `customManagers` entry with a description, driven by a comment on the line above:

```yaml
# renovate: datasource=github-releases depName=j178/prek extractVersion=v(?<version>.*)
PREK_VERSION="2025.9.2"
```

- When one dependency is pinned in two places, group the bumps so they land in one PR: `matchPackageNames` with a shared `groupName`.
- Validate the config from the local gate, with the `renovate-config-validator` pre-commit hook. See [pre-commit.md](pre-commit.md).

## Automerge

Automerge is off unless an update passes one question: **if this bump is bad, what breaks?**

| A bad bump breaks                                        | Such as                                                                                       | Update            |
| -------------------------------------------------------- | --------------------------------------------------------------------------------------------- | ----------------- |
| Only a dev machine or a CI check, and a revert undoes it | Linters, formatters, hooks, test runners, and the config files that pin them or their plugins | Automerge         |
| Something that ships, deploys, or changes live systems   | App dependencies, base images, language runtimes, IaC tools and providers, deploy pipelines   | PR a human merges |
| You can't tell                                           | A tool used for both                                                                          | PR a human merges |

Judge by what the tool does, not by the file that pins it. One `mise.toml` can hold a linter, which automerges, and a deploy CLI, which doesn't.

Put automerge in `packageRules`, never at the top level, so a new kind of dependency starts out needing a human. All matching rules apply and the last one wins, so allow by file or manager first, then take back the exceptions. For example, in a repo with mise, pre-commit, and TFLint:

```json
{
  "platformAutomerge": false,
  "packageRules": [
    {
      "description": "Local tooling: a bad bump only breaks a dev machine or a check",
      "matchManagers": ["mise", "pre-commit", "tflint-plugin"],
      "matchUpdateTypes": ["minor", "patch"],
      "groupName": "local tooling",
      "automerge": true
    },
    {
      "description": "Runtimes and deploy tools reach production, so a human merges them",
      "matchManagers": ["mise"],
      "matchDepNames": ["node", "python", "kubectl", "helm"],
      "groupName": null,
      "automerge": false
    }
  ]
}
```

Build both lists from the pins in the repo. Use `matchManagers` for a file Renovate reads natively, and `matchFileNames` for one that a `customManagers` entry reads.

Automerge is only as safe as the checks behind it:

- Never set `ignoreTests: true`. It makes Renovate treat every check as passed, so a broken bump lands on main. In a repo with no CI, leave automerge off.
- CI has to run the tool being bumped. `script/cibuild` runs the whole local gate, so hook and linter bumps get tested. A tool no check runs stays a PR.
- Keep the default `automergeType: "pr"`. The house pipeline runs on pull requests and on pushes to main, so a branch with no PR never gets a check.
- Set `platformAutomerge: false`, so Renovate checks the results itself. The platform's own automerge can merge before the checks pass when the branch has no required status checks. Leave it on only where the checks are required.
- Major updates stay PRs, even for local tooling, because they often need a config change.

## Where the pins live

Renovate bumps what the other references pin. Actions pinned by SHA in pipelines get fresh digests (see [cicd.md](cicd.md)), tools in `mise.toml` follow [mise.md](mise.md), and hook revs follow the gate itself. Exact pins plus automated bumps beat loose ranges that drift silently.
