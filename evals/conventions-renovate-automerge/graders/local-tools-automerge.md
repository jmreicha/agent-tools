---
type: llm
weight: 2
focus: { source: file, path: renovate.json }
---

Facts about Renovate: automerge is off unless a rule turns it on. Every matching entry in `packageRules` applies in order, and the last one wins. A rule with several `match*` fields needs all of them to match. The `mise` manager reads `mise.toml`, `pre-commit` reads `.pre-commit-config.yaml`, and `npm` reads `package.json`.

Work out which updates this config automerges. Judge only the linters and hooks: `shellcheck` and `actionlint` in `mise.toml`, and the hook revs in `.pre-commit-config.yaml`.

PASS if minor or patch updates automerge for all of them. FAIL if any of them never automerges. Ignore what happens to every other dependency.
