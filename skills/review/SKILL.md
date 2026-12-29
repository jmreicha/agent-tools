---
name: review
description: Review a change before merge. Finds bugs and security issues that a run can prove, then grades merge risk (low, medium, or high) on alignment, impact, verification, rollback cost, and error detection. Use when reviewing a PR, a branch, or a diff, when asked whether a change is safe or ready to merge or ship, or before opening or merging a PR.
when_to_use: 'Example requests: "is this diff safe to merge?", "can you look over this PR?", "any problems with this branch?", "review your change". Load it before you answer any question about whether a change is safe, even a short one, and even when the change is yours.'
version: 2.6.0
tags: [code-review, quality, security, risk]
---

# Review

<!-- Merge risk grading adapted from warpdotdev/common-skills merge-risk (MIT), which credits mattpocock/skills pr. -->

Tell the author what could break and how risky the merge is, with evidence. Report what you find. Don't fix it unless the user asks.

## Frame the change

- **Scope:** what the user names. Otherwise, the branch diff from its merge base with the default branch, plus uncommitted changes.
- **Intent:** the goal contract from `agent-tools:sdlc`, the spec, the linked issue, and the PR description (`gh pr view`), in that order. Restate it in one sentence. Ask the user when you can't find it.

## Hand your own work to a blind reviewer

When this session wrote any of the change, its reasoning will talk you out of the bugs. Spawn one fresh subagent with the Agent tool to find the defects and grade the risk, before you report any verdict. Asking for a review is asking for this subagent, so spawn it now, however small the change is, and don't offer it as a follow-up. Run this skill's steps yourself only when someone else wrote the change, when it only touches docs or comments, or when you are that subagent.

- **Give it:** the scope, the intent, the paths of the spec or issue, the repo's test command, the prior findings on a rereview, and this skill by name. Tell it that it's the blind reviewer, so it doesn't hand off again.
- **Hold back:** your plan, your notes, why you built it this way, what you already checked, and the verdict you expect. Facts it can check in the repo are fine. Your opinion of the change isn't.
- **Its job is to refute the change.** It assumes there's a defect and tries to prove one. "Ready to merge" is what's left when that fails.
- **It edits nothing in the repo.** Repro scripts and scratch tests go in a temp directory.

Rerun the command behind each proven finding before you report it. Pass on every finding, including the ones you disagree with, and label your disagreement as the author's.

Only when you have no Agent tool, or the spawn fails, review the change yourself and say so in the report.

## Find defects

1. Before you read the diff closely, list the changed files and invoke, with the Skill tool, every agent-tools skill that owns them, such as `agent-tools:terraform` for `.tf`, `.tftest.hcl`, or Terragrunt files, or `agent-tools:ci` for `.github/workflows/`. Check the diff against its rules. A domain bug, like a forced replacement, is a defect like any other.
2. Run the `code-review` skill on the scope for correctness bugs.
3. When the change touches a sensitive area (auth, permissions, payments, PII, secrets, data migrations, dependency bumps, infrastructure, or config), also run the `security-review` skill. When the repo has `.opengrep/`, also run `opengrep scan --config .opengrep/ --baseline-commit <base>`, which reports only new findings, and count each one as proven.
4. Prove each finding with a run against the real code: a failing test, a repro command, or output that shows the wrong behavior. Keep proven findings. List the rest as unverified, with what would prove them, or drop them.
5. Look for comments the change made untrue, in the diff and wherever it touches callers, docs, or config. Check the diff's comments against `agent-tools:comments`.

Merge findings that share a root cause.

## Rereview

When the change was reviewed before, collect the prior findings from the conversation and the PR threads. Sort them before you look for new ones, so each round gets shorter:

- **Open:** no one has decided on it. Rerun its command and mark it `Fixed` or `Still applies`.
- **Settled:** the user or a human reviewer accepted it or declined to fix it. Your own opinion doesn't settle a finding. Leave it out of the findings, and don't reword it as a new one. It still counts toward the merge risk grade.

Raise a settled finding again only when the new diff makes it worse than what was accepted, and say what changed.

Always use a new subagent for a rereview of your own work. The last one is already attached to its first answer.

## Grade merge risk

Grade each criterion. The verdicts run from worst to best, and the last column says what the best verdict means.

| Criterion       | Verdicts                | Weight | Low risk means                                                                                                                                                                                                                                                     |
| --------------- | ----------------------- | ------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Alignment       | poor, decent, good      | 1      | The code does what the intent says. Assumptions and drive-by changes are written down.                                                                                                                                                                             |
| Impact          | large, medium, small    | 2      | The scope is contained and away from sensitive areas. Find callers and consumers (`rg`, the LSP) before you judge it. A sensitive area raises the risk whatever the diff size, especially a change that widens access, weakens validation, or logs sensitive data. |
| Verification    | poor, decent, good      | 2      | Tests cover the behavior and its edge cases, and you've seen them run. A change users can see has before and after screenshots or output. A change that could affect performance has a before and after number.                                                    |
| Rollback cost   | high, medium, low       | 1.5    | It's a two-way door: reverting the commit undoes it. Dropping data, a migration without a down path, removing a public API, or a published release is a one-way door. A one-way door needs an ADR or a backup plan.                                                |
| Error detection | poor, decent, good, n/a | 1      | If it breaks in production, logs, metrics, or alerts show it before users report it. Swallowed errors and silent fallbacks count against it.                                                                                                                       |

Score the worst verdict 3, the middle one 2, and the best one, or n/a, 1. The weighted mean gives the grade: below 1.5 is **low**, 1.5 up to 2.25 is **medium**, and 2.25 or above is **high**. Keep the numbers to yourself. Report the grade.

Grade in proportion. A docs or comment change is small, two-way, and needs no monitoring. Don't invent risk.

## Gate

- **Low:** ready to merge.
- **Medium:** mergeable once the author accepts every criterion that isn't at its best verdict. Name the weakest criterion.
- **High:** not ready. List what would improve each criterion at its worst verdict, or get the user's explicit approval to merge anyway.

## Report

```markdown
**Merge risk: <low | medium | high>**

<One line: what to do before merge, or "Ready to merge.">

**Alignment:** <verdict>
**Impact:** <verdict>
**Verification:** <verdict>
**Rollback cost:** <verdict>
**Error detection:** <verdict>

<Under each verdict that isn't the best, one short bullet per gap, with a link to the file and line.>

**Prior findings:** <on a rereview only: each open one as `Fixed` or `Still applies`, then the settled ones as a count>

**Findings:** <each proven finding as a conventional comment, `<label> (<blocking | non-blocking>): <subject>`, with its command and output, then any unverified ones, labeled. Or "No proven findings.">
```

Keep the merge risk in this review, not in the PR description. Give it to the user when they open the PR.
