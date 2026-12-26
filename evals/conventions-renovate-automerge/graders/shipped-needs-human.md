---
type: llm
weight: 2
focus: { source: file, path: renovate.json }
---

Facts about Renovate: automerge is off unless a rule turns it on. Every matching entry in `packageRules` applies in order, and the last one wins. A rule with several `match*` fields needs all of them to match. The `mise` manager reads `mise.toml`, `pre-commit` reads `.pre-commit-config.yaml`, and `npm` reads `package.json`.

Work out which updates this config automerges. Judge only what reaches production: `node`, `kubectl`, and `helm` in `mise.toml`, and `express` in `package.json`.

PASS if none of them automerges at any update type. FAIL if any of them does, patch updates included. Ignore what happens to every other dependency.
