---
name: adr
description: Record architecture decisions as ADRs. Matches the repo's existing ADR folder, format, and numbering first, and otherwise sets up the adrs CLI with MADR (context, considered options, decision outcome, consequences) in docs/adr. Use when making or recording a decision that is hard to reverse or that others may later ask "why" about, when superseding or changing the status of an ADR, or when the user mentions an ADR, a decision record, or adrs.
version: 1.2.0
tags: [adr, decisions, documentation]
---

# ADR

Record one decision and why we made it, so the next person doesn't relitigate it.

Write an ADR for a decision that's hard to reverse, crosses more than one component or team, or that someone may ask "why" about later. Don't write one for a routine choice. For how we plan to build something, write a design doc with `agent-tools:docs` instead.

## Match the repo first

Find the existing ADRs before you write anything:

```bash
adrs config
git ls-files | rg --ignore-case '(^|/)(adrs?|decisions)/|\.adr-dir$|adrs\.toml$|\.log4brains\.yml$'
```

Common places are `doc/adr`, `docs/adr`, `docs/adrs`, `docs/decisions`, and `docs/architecture/decisions`.

When the repo has ADRs:

- Read the two newest. Match their format, sections, filename pattern, numbering, status words, and frontmatter.
- Use `adrs` when the set follows the adr-tools or MADR layout (`.adr-dir`, `adrs.toml`, or `NNNN-title.md` files). Pass `--format madr` for MADR.
- When you use `adrs` and the repo root has no `adrs.toml`, add one with `adr_dir` set to the existing folder and `no_edit = true`. When the file exists, add only the keys it's missing and keep the rest.
- When `adrs` can't produce the repo's format (log4brains, a wiki export, another numbering scheme), copy the newest ADR by hand and keep its shape.

## Set up when there are none

Copy the house [`adrs.toml`](../scaffold/files/base/adrs.toml) to the repo root. It sets the MADR format, `docs/adr`, and no editor, and makes `adrs doctor` fail on a leftover placeholder. When the repo keeps docs somewhere else, change `adr_dir` to a folder under that.

`adrs` fails until the folder exists, so create it, then record the choice to use ADRs as number 1:

```bash
cp <this skill dir>/../scaffold/files/base/adrs.toml .
mkdir -p docs/adr
adrs new -t system "Record architecture decisions with adrs"
```

To add the commit check and the `AGENTS.md` rules too, use `agent-tools:scaffold`.

## Write the ADR

```bash
adrs new -t <tag> "<the decision, as an action>"
```

- Pass `--no-edit` when the repo has no `adrs.toml` with `no_edit = true`. Without it, `adrs` opens an editor and the command hangs.
- Name the ADR with the decision, not the question: "Use Postgres for persistence", not "Database choice".
- Leave `:` out of the title, because `adrs` writes it into the YAML without quotes.
- Keep one decision per ADR.
- Fill in the sections below, and delete the optional ones you leave empty. In a repo with another format, put the same content under its headings.
- **Context and Problem Statement:** the forces and facts that make a decision necessary now. Give numbers and constraints, not background history.
- **Considered Options:** every option, the chosen one first. An ADR with one option isn't a decision.
- **Decision Outcome:** what we do, as an action: "We use X for Y." Give the reason, and why we rejected each other option, in one line each.
- **Consequences:** what gets easier, what gets harder, and what we now have to do or watch. Read the code the decision touches first. Then cover the bad ones, writing "none" for any that don't apply:
  - **Cost:** what we trade away, such as data that can go stale, and the cost and upkeep of anything new we run.
  - **Operations:** what happens when the new part is down or slow, and how we'll know (metrics, alerts).
  - **Security:** what data it now holds or exposes, and how we protect it.
- Write in "we", and follow `agent-tools:docs` for the prose. An ADR is explanation mode.

## Change an ADR

- Leave an accepted ADR's decision alone. To change it, write a new ADR with `adrs new --supersedes <number> "<new decision>"`, which marks the old one superseded.
- Relate two ADRs with `adrs link <from> "<kind>" <to>`, such as `adrs link 5 Amends 2`.
- The house `adrs.toml` starts an ADR as accepted, for a decision the user has made. When it's still open, pass `--status proposed`, and run `adrs status <number> accepted` once the user accepts it.
- Fix typos and broken links in place.

## Check

```bash
adrs doctor
```

Fix every error and warning it reports. A literal `...` counts as a placeholder. Then run the prose checks in `agent-tools:docs` on the new file.

Report the ADR's path, its status, and any ADR it supersedes or links to.
