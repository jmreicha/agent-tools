# CI pipelines

The contract: a pipeline calls `script/cibuild` and holds only what the platform owns. Test and build commands live in the verbs, so CI and humans run the same commands, and a pipeline change is a workflow review, not a build review.

`script/cibuild` runs the local gate too, `pre-commit run --all-files` or `prek run --all-files`, so the commit gate and the pipeline gate are one gate. See [pre-commit.md](pre-commit.md).

## What stays in the pipeline

| Piece       | Rule                                                           |
| ----------- | -------------------------------------------------------------- |
| Triggers    | Push and pull request, nothing fancier until needed.           |
| Permissions | Least privilege: `contents: read` until a job needs more.      |
| Runners     | The platform default, pinned by label when fleet drift bites.  |
| Concurrency | Cancel the superseded run of the same branch.                  |
| Caching     | Keyed on the lockfiles and tool files, such as `mise.toml`.    |
| Secrets     | Referenced by name. The values stay out of the file.           |
| Deploy      | A separate job, gated on the CI job, calling `script/release`. |

<!-- vale Google.Headings = NO -->

## GitHub Actions

<!-- vale Google.Headings = YES -->

Invoke `agent-tools:ci` before you write or change a workflow. It owns the workflow layout, SHA pins, security rules, and the `arbitre` checks. The job it writes installs the tools from `mise.toml` and runs `script/cibuild`.

<!-- vale Google.Headings = NO -->

## GitLab

<!-- vale Google.Headings = YES -->

`.gitlab-ci.yml`:

```yaml
ci:
  variables:
    # script/cibuild checks every commit message since the last tag.
    GIT_DEPTH: 0
  script:
    - script/cibuild
```

## Layout

Every pipeline file, on any platform, follows [the house YAML layout](yaml.md): an opening comment, blank lines between jobs, reasons above their keys, and `###` headings when the file is long.

## The drift rule

When a pipeline grows a command, an inline `pytest`, a build step, a curl, move the lines into a verb and call the verb from both places. Two copies of one command drift apart, and then CI proves something local never runs.
