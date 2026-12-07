---
name: clean
description: Mise en place for a repo. Clears junk from the working tree, git state, agent leftovers, and machine caches, then sets the table (synced branch, tools installed, tests green) so work starts clean. Use at the start of a coding task, before shipping, when the repo or disk is cluttered or slow, or when invoked as /clean.
version: 1.0.0
tags: [workflow, cleanup, setup]
---

# Clean

_Mise en place_: everything in its place before the work starts. Junk that collects between the mechanical checks slows every later step: stale build output, forgotten scratch files, merged branches, caches nobody prunes.

## Modes

- **Set the table**, when another skill or `agent-tools:sdlc` calls it at the start of a task: the working tree, agent leftovers, and prep. Keep it under a minute.
- **Full**, when the user runs `/clean`: every section below.

## Sort before you delete

List every candidate first, read-only, then sort each into one of two piles:

- **Safe** is anything a command regenerates and nobody wrote by hand: gitignored build output (`dist/`, `build/`, `*.egg-info`), tool caches (`__pycache__`, `.pytest_cache`, `.ruff_cache`, `.mypy_cache`, `.terraform/` provider caches), logs, `.DS_Store`, and temp files the agent made this session. Delete these without asking.
- **Ask** is everything else: untracked files, gitignored files a person wrote (local config such as `*.local.*`, `.envrc`, secrets files), branches, stashes, worktrees, and anything bigger than a prune. List them in one message, with why each looks stale, and delete only what the user approves.

Dependency dirs (`node_modules`, `.venv`) are regenerable but slow to rebuild. Leave them unless they're broken or the user asks. Never delete a tracked file, and never run a blanket `git clean -fdx`. Delete by explicit path.

## Working tree

`git status --porcelain --ignored` lists untracked (`??`) and ignored (`!!`) paths. Sort each one.

## Agent leftovers

Files and processes this session or an earlier agent made and forgot: scratch scripts, debug prints in the diff, notes and plans outside the repo's docs, kept eval or test temp dirs, and background processes (dev servers, watchers) still running. The agent's own temp files from this session are safe. Leftovers from earlier sessions go on the ask list.

## Git state (full)

- `git fetch --prune` drops refs for branches deleted on the remote. It's safe.
- `git branch --merged main` lists branches whose work is in main. Ask before deleting them.
- Branches with unmerged commits, every stash (`git stash list`), and worktrees (`git worktree list`) hold work. List them with their last commit date. Ask.
- `git worktree prune` removes records for worktree dirs that no longer exist. It's safe.

## Machine caches (full)

Report sizes first. These prune only what nothing uses, so they're safe: `brew cleanup`, `mise prune`, `uv cache prune`, `go clean -testcache`, `docker image prune` (dangling only). Anything broader, such as `docker system prune -a`, Docker volumes, or `npm cache clean --force`, goes on the ask list, because it slows every other project's next build.

## Speed and weight (full)

Measure, report, and hand fixes to `agent-tools:optimize`. Don't fix them here.

- **Slow loop:** time the test suite and the pre-commit hooks once each. List the slowest tests (`pytest --durations=10`, `go test -json`) and hooks.
- **Repo weight:** `git count-objects -vH` for the size. List the 10 largest blobs in history. Suggest `git maintenance run` when loose objects pile up, and Git LFS or removal for large binaries.

## Code junk (full)

Follow `agent-tools:refactor`'s [find step](../refactor/references/find.md) to list duplication, dead code, and unused dependencies. Report them, and hand them to `agent-tools:refactor`. Don't change code here: refactor pins behavior with tests first.

## Set the table

After cleaning, in both modes:

1. `git fetch`, then say how far the branch is behind its base. Ask before you rebase or merge.
2. Install the pinned tools with `script/bootstrap`, or `mise install` when there's no bootstrap script.
3. Run the tests once with the repo's entry point (`script/test`, `make test`), and record the result. Name any test that already fails, so later work isn't blamed for it.

The table is set when the tree has no safe junk left, the tools are installed, and the baseline test result is recorded.

## Report

One short block: what was deleted and the space freed, the ask list, the branch status, the baseline test result, and any speed or weight findings with their numbers.
