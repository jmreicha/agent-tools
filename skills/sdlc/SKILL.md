---
name: sdlc
description: Entry point for software work. Sets a measurable goal with done checks, finds the lifecycle stage (design, spec, test, implement, security review, observe, refactor, docs, ship, learn), and routes to the matching agent-tools skill and any domain skill, such as Terraform. Splits a prompt that holds several tasks and runs the independent ones in parallel subagents. Use when starting any coding, infrastructure, or docs task, when one prompt asks for several things, when asked "where do I start", "set a goal", or "what does done look like", or when invoked as /sdlc.
version: 2.4.0
tags: [workflow, planning, routing]
---

# SDLC

Set the goal, find the stage, and hand off to the skill that owns it. Every skill below also works on its own.

## Size the task first

- Trivial (a typo, a fix of one line, a question): skip this skill. Answer or do it, and apply any domain skill that matches.
- Small (one file, one behavior): write the goal in one line, then go straight to the stage. It still ends with the [lessons pass](#end-with-the-lessons-pass).
- Larger: write the full goal contract, then walk the stages in order, and build it in [three passes](#build-in-three-passes). Skip a stage only when it doesn't apply, and say which one you skipped and why.

## Write the goal contract

Write this before any code. Keep it under 10 lines.

```markdown
**Goal:** <one outcome, with a number when there is one>
**Read first:** <files, issue, design doc>
**Out of scope:** <what must not change>
**Done when:** <exact command> shows <expected output>
```

- Write every done check so the transcript proves it: a command and the output it must print. "Tests pass" is vague. "`go test ./retry/...` exits 0" is a check.
- When the work patches, overrides, or works around software someone else maintains, invoke `agent-tools:research` first and run its upstream check, and add its answer to the contract as `**Upstream:**`. Do this even when a handoff or ticket already names the fix.
- Quote the repo's entry points in done checks: `script/test` or `make test` when they exist. A check that quotes the verb survives a tool change.
- Never delete, skip, or weaken a test to meet a check.
- After 3 failed attempts at the same check, stop. Report the root cause and the decision you need.
- For long, mechanical work with a clear stop (a migration, a coverage lift), give the user a line to paste into the `/goal` command: `/goal <done check>, without weakening tests`. The `/goal` evaluator reads only the transcript, so the check must print its result.

## Set the table

For small and larger tasks, invoke `agent-tools:clean` before the first stage, even when the task is one function in one file. It clears safe junk, installs the tools, and records the baseline test result, so a later failure is never one that was already there.

## Split several tasks

When one prompt holds two or more tasks, sort them before you start any. Run the isolated ones in parallel subagents, because one at a time makes the user wait for work that never depended on each other. This skill is the user's standing request for those subagents, so don't ask again.

A task is **isolated** when all of these hold:

- It needs no result, decision, or name from another task in the prompt.
- You can list the files it will change, and no other task changes them. Shared files count, such as a lockfile, a changelog, or generated docs.
- It needs no answer from the user. Ask every open question first, in one message.
- It's bigger than a fix of a few lines. A new function with its own tests is big enough, so hand it off even when you could write it faster yourself.
- It changes nothing outside the repo. Applies, deploys, pushes, and tickets stay with you.

When two or more tasks pass every check, you must start them in subagents. Doing them one after another yourself fails this skill, however small they look.

Then run them:

1. Show the split in a few lines: which tasks run in parallel, which wait, and what each one waits for.
2. Set the table once, before anything starts. Subagents skip it.
3. Start all the isolated tasks in one message, up to 5 at a time. Give each subagent its own goal contract, the files it owns, the stage and domain skills to load, and the smallest test command that covers its work. Subagents don't see this skill, so copy the three passes into the brief of a larger task, and the bug steps into the brief of a bug fix.
4. Tell each one to change only the files it owns, to leave git and the full test suite to you, and to stop and report when it needs another file. Everyone shares one working tree, so a stray `git stash` or formatter run breaks the others.
5. Meanwhile, work on the tasks that aren't isolated, as long as they stay out of files a subagent owns.
6. When all of them finish, read the combined diff, run each done check and the full suite yourself, and review the whole change once with `agent-tools:review`. A subagent's "done" is a claim until you've seen the output.

Tasks that share files run in order, in one agent. Use a worktree to separate them only when the user asks for one.

## Route by stage

The lifecycle runs in this order. Most tasks enter partway through.

| Stage              | Skill                                                                                                                                                                                                                                           | Stage is done when                                                                                 |
| ------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| Issue, design, ADR | the `grilling` skill to stress-test the plan when it's installed, `agent-tools:research` for docs and prior art, `agent-tools:adr` to record the decision, `agent-tools:docs` for a design doc, `agent-tools:planning` to break it into tickets | The decision and its reason are written down, and the work is in tickets that each say why         |
| Specs              | `agent-tools:spec`                                                                                                                                                                                                                              | Each behavior is an obligation the user approved, which a test can check                           |
| Failing tests      | `agent-tools:testing`                                                                                                                                                                                                                           | A test failed for the expected reason                                                              |
| Implement          | `agent-tools:testing` loop, plus the domain skill                                                                                                                                                                                               | The done checks pass after the last pass                                                           |
| Security review    | `agent-tools:review` (bugs, security, and merge risk)                                                                                                                                                                                           | Every proven finding is fixed or recorded, and merge risk is low, or medium with the reason stated |
| Observe            | Run the real artifact. Use the Honeycomb skills when the service sends traces there.                                                                                                                                                            | Evidence from the running system, not a proxy                                                      |
| Refactor           | `agent-tools:refactor`, then the `/simplify` command                                                                                                                                                                                            | The pinned tests still pass, and any bug found is reported with a skipped test                     |
| Docs and diagrams  | `agent-tools:docs`, `agent-tools:diagram`                                                                                                                                                                                                       | The prose checks in the docs skill pass                                                            |
| Ship               | `agent-tools:clean` for agent leftovers, then `agent-tools:pr`                                                                                                                                                                                  | CI is green                                                                                        |
| Learn              | `agent-tools:learn`                                                                                                                                                                                                                             | The quick pass ran, and each approved lesson is in a skill, rule, or check                         |

## Build in three passes

The first version shows you what the problem really is, and the pattern gets clear on the second and third. So a larger feature or implementation gets three passes inside the Implement stage, each one questioning the approach as well as the code:

1. **Make it work.** Build the simplest version that passes the done checks.
2. **Find the pattern.** Reread the whole diff, and write down what you know now that you didn't when you started. Reshape the code around it, such as a shared function, a type, or a table that replaces branches. Rewrite it when a different shape is simpler.
3. **Make it simpler.** Reread the result as the next person who has to change it. Remove the options, layers, and special cases that the new shape made unnecessary.

Stay inside the goal contract, and rerun the done checks after each pass. Keep a change only when it makes the code simpler or clearer. A pass can end with no change, as long as you reread the diff and can say which other shape you weighed and why it lost.

## Fix the kind of bug, not just the bug

Every bug fix, whatever its size, gets a second look once its regression test is green. Ask what let the bug happen, then look for a shape where that mistake can't be made again:

- Look for the same mistake in the code's siblings and callers.
- Prefer the fix that leaves fewer conditions. Another `if` for the failing case is often a sign that the structure is wrong. One table, one shared path, or a type that can't hold the bad value removes the branch.
- Make the reshape its own step after the fix, with `agent-tools:refactor`, and with the regression test as one of its pins.

Keep the reshape to the code that caused the bug. When the real cure is bigger, ship the small fix, and propose the cure in the report. When the small fix is already the simplest shape, keep it and say so.

## Add the domain skill

Apply a domain skill alongside the stage skill whenever its trigger matches. Don't wait to be asked.

| Trigger                                                                  | Skill                     |
| ------------------------------------------------------------------------ | ------------------------- |
| `.tf`, `.tfvars`, `.hcl`, Terraform, OpenTofu, or Terragrunt             | `agent-tools:terraform`   |
| Kubernetes YAML, Helm, Kustomize, Argo CD, Crossplane, or cluster checks | `agent-tools:kubernetes`  |
| GitHub Actions workflows, composite actions, or any CI pipeline          | `agent-tools:ci`          |
| Tags, labels, image labels, or OpenTelemetry attribute names             | `agent-tools:labels`      |
| Any diagram, or a doc that would read better with one                    | `agent-tools:diagram`     |
| Any prose: docs, READMEs, PR bodies, commit messages                     | `agent-tools:docs`        |
| Writing a script or code comments, or a comment cleanup                  | `agent-tools:comments`    |
| Slow code or infrastructure                                              | `agent-tools:optimize`    |
| Issues, milestones, or project status                                    | `agent-tools:planning`    |
| A new file or script, or a "where does this go" question                 | `agent-tools:conventions` |

For anything else, check the full skill list and use the one whose description matches.

Right before any outward write, such as a PR, issue, ticket, or commit message, load the skill that owns it, even late in a session. Routing done at the start of a long session doesn't carry that far.

## End with the lessons pass

Every small or larger task ends here, whether the done checks passed or you stopped. Once the work is finished and before you write the report, invoke `agent-tools:learn` for a quick pass over this session. This is the user's standing request for it, so don't ask first. The pass is silent unless something went wrong that a skill, rule, or check should prevent. Subagents skip it, because the main agent sees the whole session.

If you already ran the pass in this session, cover only what happened since.

## Report

End with the goal contract, each done check with its real output, the stages you skipped and why, and what's left. For a larger task, say in one line what each pass changed. For a bug fix, say what let it happen and what now prevents it. Add the lesson line only when the lessons pass produced one. For several tasks, give one line per task with its check, including any that failed or stopped.
