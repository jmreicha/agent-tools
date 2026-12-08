# Static security scans

The house static scanner is [opengrep](https://github.com/opengrep/opengrep), the open fork of Semgrep. It reads Semgrep rule YAML and has the same CLI. A repo already on Semgrep, CodeQL, or another SAST tool keeps it.

## Install

Pin it in `mise.toml`. Releases are single signed binaries, so it isn't on PyPI or npm:

```toml
[tools]
"aqua:opengrep/opengrep" = "2.1.0"
```

## Rules

Rules live in the repo at `.opengrep/`, one YAML file per topic, such as `.opengrep/python.yaml`.

- Never use `--config auto` or registry packs (`p/…`, `r/…`). They download rules from the Semgrep Registry, and `auto` sends it the project URL.
- Start from rules copied out of a maintained set, such as `AikidoSec/opengrep-rules`, and keep the source URL and commit in a comment at the top of each file. `opengrep/opengrep-rules` is no longer maintained.
- A shared rules repo is fine when pinned to a tag: `--config git+https://github.com/<org>/<rules>#v1.2.0`.
- Every rule has a `message` that says what to do instead, and a test file next to it. `opengrep test .opengrep/` runs them.
- Suppress one finding with `# noopengrep: <rule-id>` and a reason on the same line. Keep the rule.

## Gate

`--error` exits 1 on any finding, so the gate and CI fail. Scans take seconds on a small repo. When the scan is slower than about 5 seconds, move it to `stages: [manual]` and let CI run it.

```yaml
- id: opengrep
  name: scan for security bugs (opengrep)
  entry: mise exec aqua:opengrep/opengrep -- opengrep scan --config .opengrep/ --error --quiet --skip-unknown-extensions
  language: system
  types: [text]
  exclude: ^\.opengrep/ # the rule test files match their own rules
  priority: 10
```

`script/cibuild` already runs the whole gate. For results in the GitHub Security tab, have the pipeline add `--sarif-output=opengrep.sarif` and upload it with `github/codeql-action/upload-sarif`. See [cicd.md](cicd.md).
