# Page types

Use the outline for the mode you picked in [the main skill](../SKILL.md). Items marked (Vale) are checked by the `Docs` style. Check the rest yourself.

Adapted from the [Kubernetes page content types](https://kubernetes.io/docs/contribute/style/page-content-types/), the [Cloudflare content types](https://developers.cloudflare.com/style-guide/documentation-content-strategy/content-types/), and the [Nimbus recipes](https://nimbus-docs.com/) (MIT).

## How-to

Title it with the task as a verb phrase: "Rotate a signing key". No "How to" prefix and no gerund.

```markdown
# <Verb the thing>

<1-2 sentences: when and why you'd do this.>

## Prerequisites

- <Access, existing setup, decisions made, versions.>

## <Steps or phase name>

1. <One action per step. Say where, then what.>

## Verify

<A command and the output to expect. Say what to do if the output differs.>

## <Irreversible closing step, if any>

## Optional: <thing>

## Next steps

- <2-4 links: the next task, the concept behind it, the reference.>
```

- Keep the happy path unbroken. Put platform variants side by side. For alternative methods, document the recommended one and link the rest.
- Put a warning before each destructive step. A page full of warnings has the wrong happy path.
- Run Verify before any step that is expensive to undo, such as a delete or a cutover.
- Keep each phase to 10 steps or fewer. (Vale)
- Include a Verify section, and end with Next steps rather than the last step. (Vale)
- Leave out Prerequisites only when there are truly none.

## README

Use this outline only for a new README. Leave an existing README alone: don't restructure or restyle it, and change only what the user asks for.

```markdown
# <Project name>

<One sentence: what it is and who it's for.>

<Optional: one screenshot or demo, for a UI or CLI tool.>

## Highlights

- <Optional. 3-5 bullets, only when the reason to use it isn't obvious.>

## Quick start

<Copyable install commands, then a first run and the output to expect.>

## Usage

<1-3 common tasks.>

## <Whatever the project needs: Configuration, Docs, Plugins>

## Development

<Optional. How to run the tests and lint, or a link to CONTRIBUTING.md.>

## License

<Optional. One line that links to LICENSE.>
```

- Quick start is always the first heading. Readers decide from the first screen, then copy a command.
- No badges.
- Link to the changelog and to longer docs. Don't copy them in.
- Past about 300 lines, the README is turning into the manual. Move sections into `docs/`, or add a table of contents.

## Tutorial

Use the how-to outline, with two changes:

- Add an Objectives list after the intro: what the reader builds and learns.
- Add a Cleanup section before Next steps that removes what the tutorial created.

A tutorial must not fail. Pin versions, show the output of every step, and give explanation one clause and a link.

## Explanation

```markdown
# <Noun phrase naming the concept>

<One paragraph that defines it in checkable terms, such as "at least once" or "not ordered".>

## <One idea per section>

## Next steps
```

- Cover one bounded topic. Include design decisions, history, constraints, and alternatives. Recommendations and opinions belong here.
- No procedures. Code that shows the idea is fine. Code the reader follows along with belongs in a how-to.
- Say what the concept is not, as flat bullets.
- Use a comparison table when there is a real either-or.

## Design doc

A design doc is explanation mode for a system you plan to build or change. Use this outline only for a new design doc. Leave an existing design doc alone: don't restructure or restyle it, and change only what the user asks for.

```markdown
# <System or change name>

<1-2 paragraphs: what the doc covers and why now. End with what it doesn't cover: "X is not meant to replace Y.">

## Problem

<The current state and what it costs: toil, risk, incidents. Use real numbers, and name their source and date.>

## Goals and non-goals

**Must have:**

1. <Requirement with a literal value: "RPO 24 hours".>

**Nice to have:**

1. <Requirement.>

**Non-goals:**

- <What the design deliberately leaves out, and why.>

## Proposal

<The design, with a diagram of it.>

## Alternatives

<Each option with its tradeoffs. Use a comparison table when there are 3 or more options. Pair each downside with its mitigation in the same bullet.>

## Security

## Cost

## Observability

## <Whatever else the design needs>

## Rollout

### Phase 1: <name>

## Open questions

- <Question. When it's resolved, keep it and put the answer under it.>

## References

- <Links to the references page, tickets, and the full design in the repo.>
```

- Use these section names exactly, so every design doc reads the same. Leave out a section that has nothing in it, except Problem, Proposal, and Open questions.
- Security, Cost, and Observability go in that order, when they apply.
- Use diagrams liberally: one in each section that describes components, a flow, a boundary, or phases. Problem can show the current state, Proposal the design, Alternatives each option, and Rollout the phases. Draw them with the **diagram** skill (`agent-tools:diagram`), which also covers embedding.
- No status line, owner, or decision date at the top.

## Troubleshooting

Keep entries inline on the relevant page until there are about 5, then move them to a `Troubleshooting <area>` page.

```markdown
## <Exact error message, or the symptom in the reader's words>

**Cause:** <Why it happens.>

**Fix:** <A command or exact setting, not "check your configuration".>

**Verify:** <How to confirm it's fixed.>
```

- Give each entry bold Cause and Fix labels. (Vale)
- Quote the error verbatim in a code block, with real values.
- Order entries by how often they happen. Put anything that loses data first.
- Make each entry stand alone, because readers land on one entry from search.

## Runbook

Use the how-to outline. Match detail to how often it runs: give rare procedures every step and assume no prior knowledge. Add `lastVerified: <date>` to the frontmatter, and update it when someone runs every step of the procedure.

## PR description

<!-- The sketch, before and after evidence, and door wording come from mattpocock/skills pr (MIT), which credits humanlayer show-me. -->

A PR description is a briefing a reviewer reads in under a minute. Aim for about 150 words of prose, and stay under 200. Code blocks don't count.

1. Look for a PR template first, with `Read` on each path, because a `Glob` skips dot folders like `.github`: `.github/pull_request_template.md`, `.github/PULL_REQUEST_TEMPLATE.md`, `.github/PULL_REQUEST_TEMPLATE/`, `docs/pull_request_template.md`, or `pull_request_template.md` at the root. Reviewers find the same sections on every PR, so a template wins over this outline.
2. With a template, fill in its sections as written, in its order, with its exact headings. Add no section of your own, and keep each one to a few lines. Put the What and Why content in the section that asks for the change and its reason, and the ticket link in the section that asks for one.
3. With no template, use this outline, with exactly these three `##` headings. Write them as headings, not bold labels like `**What**`:

```markdown
## What

<What this change does, at the level of behavior. Name the main function, file, or flag. End with one sentence naming the test or check that proves it, such as "`script/test unit backup` passes, and the 7 new runs failed before the change.">

## Why

<The problem, and why it matters now. One or two sentences.>

## Links

- <full ticket URL, such as https://<site>.atlassian.net/browse/DBS-2948>
- <full PR URL, such as https://github.com/<owner>/<repo>/pull/38>
```

- Make every item under Links a bullet holding only the full URL, `- https://...`, so a reader sees where it goes. GitHub turns the URL into a link. Plain lines without bullets run together on GitHub. Add no label before the URL, no description after it, and no `[text](url)` wrapper. Link the thing itself, not a name for it. For a branch, link its PR. Find it with `gh pr list --repo <owner/repo> --head <branch> --state all`, or link the branch's tree URL when it has no PR.

- Link the ticket by its full URL: `- https://<site>.atlassian.net/browse/DBS-2948`. Not a bare key, not `DBS-2948 (<url>)`, and no "Jira:" label. The URL already says what it is. Find the site in the branch, commits, or the repo's earlier PRs, or with `acli jira auth status`. Ask the user when you can't find it.

- The body holds only what the change does, why, and links. Never add a follow up, next steps, out of scope, testing, or notes section, and no "Note:" lines. Caveats, bugs you spotted, and leftover work go in your reply to the user, outside the description.

- Write about the change, not about yourself. No "I added", "I haven't run it", or "I didn't check". When a test wasn't run, tell the user in your reply.

- Keep What to 2 to 4 sentences, or up to 4 short bullets, and Why to 1 or 2 sentences.

- Describe what the change does, not every line it touches. The diff shows the lines.

- Add a sketch to What only when the change has a shape that prose describes badly. Pick one: pseudocode for logic, a call tree for control flow, a file tree for a layout change, or a Mermaid sequence for interaction between parts. Draw it as a `diff` block when the point is what changed in a shape that already exists:

  ```diff
   submitForm
     createSession
  +    expandSkillMention
       launchAgent
  ```

- Show evidence as before and after. A screenshot is best for a visual change. Test or command output is next best. Name the exact test.

- Don't review the change in its own description. Bugs, missing cleanup, or doubtful defaults you spot in the diff go to the author or into review comments. When you write the description for someone else's change, put those findings after it, clearly outside the description.

- Use the project's domain words from `GLOSSARY.md` when the repo has one.

- Link issues, logs, and benchmarks. Don't paste them.

## Issue

An issue is a work order someone picks up cold, possibly months later. It must say why the work matters, not just what to do. Write it like a PR description: terse, about 150 words for a child issue and 200 at most, with each fact once. Use the same sections in the same order on every issue, and leave out an optional one rather than renaming it. When the repo has an issue form or template (`.github/ISSUE_TEMPLATE/`), or the tracker has required fields, fill those in instead and map these sections onto them.

```markdown
## Why

<The problem or the goal this serves, with evidence: a number, an error, a date, a finding. What breaks, or stays blocked, without it. Two or three sentences.>

## Changes

- <One change>, because <the reason for this change>.

## Done when

- <A checkable outcome: a command that passes, a plan with no changes, a metric under a threshold.>

## Risks and rollback

<Optional: what can go wrong while rolling it out, and how to undo it.>

## Links

<Optional: the design, ADR, diagram, dashboard, runbook, logs, and related issues or PRs this issue relies on.>

## Notes

<Optional: findings and constraints that fit nowhere above.>
```

- When Changes has more than one bullet, every bullet carries its own reason, in the same bullet, even if Why already covers it. A reader drops or defers changes one at a time, and a bare task can't be judged. A single change can rely on Why.
- Keep Why about the problem. Put the plan in Changes.
- Make Done when checkable by someone other than the author. "Works" or "is improved" isn't checkable.
- Record order and hierarchy with the tracker's links (parent, blocked by), not prose like "after sub-task 2". Prose order goes stale when tickets get renumbered or split.
- Title: an outcome, not an activity. For a numbered series, use `<Series> <n>: <outcome>`.
- Link sources, don't paste them. Each issue links what its reader needs for that issue, not the whole set. Use repo paths or permanent URLs, not links that expire.
- When the change has a shape, such as a request path or a cutover, link the diagram. When none exists and prose describes the shape badly, make one with `agent-tools:diagram` and commit it next to the design. Attach an exported image when the tracker renders it.
- Leave out Risks unless the rollout can break something, and any section that would only say "None" or repeat another.

For splitting a plan into issues and the tracker-specific fields, see `agent-tools:planning`.

For reference pages, see [reference.md](reference.md).
