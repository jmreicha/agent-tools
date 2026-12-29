---
name: research
description: Gather context before building, from current library docs and source (context7), real code on GitHub, and the web, then recommend one approach. Use when about to implement a feature, adopt or upgrade a library, choose between approaches or technologies, or see how other projects solved a similar problem. Also use before you patch, override, fork, or work around a bug or limit in software someone else maintains, even when the task arrives as a ready plan or handoff, to see where upstream stands first.
when_to_use: 'Example requests: "pick up this handoff and fix the chart bug", "the vendor chart breaks our deploy, work around it", "should we patch this library or wait for upstream?", "which queue should we use?". Load it before you write any workaround, override, or patch for a third-party tool, even when the plan already names the fix.'
version: 2.2.4
tags: [research, planning, documentation]
---

# Research

Find out how the library and other projects actually work before you build, so the plan rests on facts instead of memory.

## Ask what you can't look up

Ask the user only for what the repo and the request don't tell you:

- Requirements and constraints.
- Preferred libraries or approaches.
- Docs or links they trust.
- What matters most: performance, simplicity, or maintainability.

Skip the questions the user already answered.

## Read current docs and source

Use the `ctx7` CLI for every library, even ones you know. Your memory may predate the version the repo uses.

```bash
ctx7 library "<official name>" "<the question>"
ctx7 docs </org/project> "<the question>"
ctx7 code </org/project> "<regex or symbol>"
ctx7 get-upgrade-guide </org/project> <from-version> <to-version>
```

- Pin the version the repo uses: `/org/project/<version>`.
- Use `ctx7 code` when the docs are thin and the source holds the answer, such as a default value or an error path.
- Use `ctx7 get-upgrade-guide` for any upgrade or migration.

## Check where upstream stands

Do this before you build a workaround, override, patch, or fork for third-party software, and before you adopt it. Upstream may have fixed the problem, rejected the fix, or be replacing the part you're about to patch. A plan or a linked issue that someone hands you is a starting point, not proof that this was checked.

```bash
gh release list --repo <org/repo> --limit 15
gh search issues "<symptom or symbol>" --repo <org/repo> --include-prs
gh issue view <number> --repo <org/repo> --comments
gh api repos/<org/repo>/milestones
gh api "repos/<org/repo>/contents/<path to the broken file>"
```

When `gh` or the shell can't reach GitHub, fetch the same pages with WebFetch: `https://github.com/<org/repo>/releases`, the issue URL, and the file itself at `https://raw.githubusercontent.com/<org/repo>/<tag or branch>/<path>`. Read the chart or plugin repo the same way. Read the one raw file rather than downloading a release archive. Don't stop at a blocked command.

Answer all four questions, each with a link, even when one of them stays open:

1. **Fixed already?** Look past the pinned version, at newer releases and at pre-releases of the next major. Then read the broken file at the newest release tag, at the next major's pre-release tag, and on the default branch. When it's gone or rewritten at one of them, that version drops the problem, and so does the reason for a long-lived workaround.
2. **Known?** Read the whole issue with its comments and linked PRs, for a workaround, a maintainer's decision, or a stalled fix. Search the chart, docs, and plugin repos too, not only the main one.
3. **Where is it going?** Look for a rewrite, a deprecation, an end of life date, or a migration that would undo the work. When the next major removes or rewrites the broken part, say so plainly, and weigh moving to it against building the workaround.
4. **Still the right tool?** Compare what the user needs with what the tool brings. When they use one part of a bigger tool, such as one database engine in a multi-engine platform, name a smaller tool that does only that part, and say what switching would cost. When you can't look tools up, still name the best known one, and say you haven't checked it.

Tell the user what you found before you build, and recommend one: upgrade, wait, use upstream's workaround, switch tools, contribute the fix, or build our own. For our own, say what upstream change would let us delete it.

When the problem is real and unreported, reproduce it on the newest release without our setup around it, then offer to file it. Post nothing upstream until the user agrees.

## Find real code

Search GitHub for code that would appear in a file, not prose:

```bash
gh search code "oauth2.Config{" --language go --limit 20
```

- Good queries: `oauth2.Config{`, `rate.NewLimiter`, `runs-on: ubuntu-latest`.
- Bad queries: `oauth tutorial`, `best practices`.
- Run one search for the main pattern and one for its error handling: retries, timeouts, and empty results.
- Prefer maintained repos with recent commits. Check that the version matches.
- Search issues for known bugs and workarounds before you trust a pattern: `gh search issues "<error or symbol>" --repo <org/repo>`.
- To read one repo in depth, clone it shallow into the scratchpad and search it with `rg`, or with `ast-grep` for code structure, such as every call to a function.

## Read the web last

Use `WebSearch` and `WebFetch` for tradeoffs, design discussions, and anything the docs don't cover. Prefer official blogs and pages from the last year. Fetch the links the user gave first.

- Use `WebSearch` with `mode: "extended"` when a standard search comes back thin or stale, or for releases from the last few weeks.
- When `WebFetch` fails or returns an empty shell, the page likely renders with JavaScript or blocks bots. Read it with `agent-browser read <url>` instead. Run `agent-browser skills get core` first if you haven't used it this session.

## Match depth to risk

| Scenario                | Goal                                    | Queries                   |
| ----------------------- | --------------------------------------- | ------------------------- |
| Well known pattern      | Confirm the recommended pattern         | 1 doc, 1 code             |
| Standard feature        | Confirm the common approaches           | 1 doc, 1-2 code           |
| New kind of feature     | Compare alternatives and tradeoffs      | 2-3 doc, 3-4 code         |
| Critical infrastructure | Understand failure modes and edge cases | Several from every source |

Default to a quick scan. Go deeper when the user doesn't know the technology, the risk is high (security, data integrity, performance), or the codebase has no pattern to copy.

## When a source fails

Record the exact error, keep going with the other sources, and say what's missing and what you assumed because of it. If `ctx7` fails with a quota error, tell the user to run `ctx7 login` or set `CONTEXT7_API_KEY`. Don't fall back to memory without saying so.

## Report

```markdown
## Research: <feature>

**Recommendation:** <one approach, and why it fits the requirements>

**Patterns found:**

- <pattern> (<source>)

**Upstream:** <fixed, known, unreported, or being replaced, with links. Leave out when no third-party problem is involved>

**Tradeoffs:**

- <approach A>: <when it wins, what it costs>
- <approach B>: <when it wins, what it costs>

**Implementation notes:**

- <a finding that changes the code, a pitfall, a config detail, how to test it>

**Open decisions:** <what the user must choose, and why>

**Sources:** <docs pages, repo/file links, articles>
```

Label a guess as a guess: "My best guess is…". Don't start implementing until the user approves the approach.
