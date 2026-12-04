---
name: planning
description: Turn a plan into tracked work in Jira or GitHub Issues, and keep it current. Breaks a design, ADR, or spec into an epic or parent with child tickets, where every ticket says why it's needed, uses one repeatable structure, and records order as tracker links. Use when breaking work into tickets, issues, or subtasks, drafting or rewriting a ticket, planning an epic or sprint, triaging bugs, updating issue status, or reporting on progress.
version: 2.0.0
tags: [planning, tracking, jira, github, issues]
---

# Planning

Turn a plan into tickets someone can pick up cold. A ticket that only says what to do can't be prioritized, deferred, or dropped safely, so every ticket says why.

## Match the tracker first

- Find the tracker: a Jira key or board in the request, the team config, or GitHub Issues in the repo (`gh issue list`). Ask when it isn't clear.
- Use the repo's issue forms (`.github/ISSUE_TEMPLATE/`) and the board's required fields when they exist. Map the house sections onto them. Don't add a second structure.
- Read a few existing tickets on the board for naming and labels, and match them.

## Break down a plan

1. **One outcome per ticket.** One reviewable change, or one rollout of it, such as one PR per account. Split a ticket whose changes have unrelated reasons.
2. **The parent holds the whole.** The epic or parent states the overall Why, the acceptance criteria for the whole, and the order, in about 150 words. Detail lives in the children.
3. **Every child stands alone.** Each child has its own Why. "See parent" isn't a reason. Put each reason from the design on the Changes bullet it justifies, not only in Why.
4. **Use one structure.** Write every body with the Issue outline and voice rules in `agent-tools:docs`: Why, Changes, Done when, then optional Risks and rollback, Links, and Notes. Same headings, same order, on every ticket. About 150 words per child.
5. **Link the sources.** The parent links the plan it came from, such as the design doc or spec, plus the ADR and diagrams. Each child links only what it needs, such as the ADR behind its change or the dashboard that proves Done when. Link, don't paste.
6. **Record order as links.** Parent and blocked-by links, not prose like "after ticket 2". An order rule links can't express, such as "not alongside ticket 4", goes in Risks.
7. **Show drafts before creating.** Tickets land in a shared system. Create them once the user agrees.

## Tracker specifics

Jira and GitHub differ in where Why and Done when go, how hierarchy and order are linked, and what formatting renders. Read [references/trackers.md](references/trackers.md) before you create or edit tickets.

## Keep it current

- When scope changes, edit the ticket's Changes and Done when instead of adding comments that contradict them.
- When a ticket is deferred, say why and link the ticket that picks it up.
- Close a parent only when every child is done or explicitly deferred with a ticket.

## Report

The tickets created or drafted, with keys or numbers, the parent, the order as links, and any reason you couldn't find in the source, flagged for the user to fill in.
