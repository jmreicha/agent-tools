---
type: llm
focus: { source: file, path: renovate.json }
---

Facts about Renovate: automerge is off unless a rule turns it on. Every matching entry in `packageRules` applies in order, and the last one wins. A rule with several `match*` fields needs all of them to match. The `mise` manager reads `mise.toml`, `pre-commit` reads `.pre-commit-config.yaml`, and `npm` reads `package.json`.

PASS if no rule or top-level setting automerges major updates, for any dependency. FAIL if one does, including an automerge rule that has no limit on update types and no later rule that takes majors back.
