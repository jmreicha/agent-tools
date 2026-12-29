# Agent instructions

<!-- One paragraph: what this repo is, and who or what depends on it. -->

## Layout

<!-- Where to start reading, one line per path. Only what the names don't already say. -->

## Required

<!-- What breaks when someone doesn't know it: deploys on push, generated files, required order. -->

- Write a failing test before you change behavior. When the repo has specs (`*.yass.yaml`), change the spec first.
- Write commits as Conventional Commits, such as `fix(api): retry on 502`. The type sets the next version.

## Commands

```bash
script/setup    # once per clone
script/cibuild  # before every push, everything CI checks
```

## Architecture decisions

ADRs live in `docs/adr/`. Write one when a change picks one approach over a real alternative. Routine fixes and version updates don't need one.

```bash
mise exec -- adrs new -t <tag> "Short title without colons"
```

- Fill in the context, every option you considered, and the outcome with its reason. `adrs doctor` fails the commit on leftover placeholders, and on a literal `...`.
- Keep an accepted ADR's decision as it is. Replace it with `adrs new --supersedes <number>`, or narrow it with `adrs link <new> Amends <old>`.

## Keep this file true

- Update it in the same change that moves a path, or changes a command or a rule.
- Link to a doc instead of repeating it.
