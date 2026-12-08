---
name: discovery
description: Read-only inventory, done once, and assessment of existing infrastructure at the start of an effort, such as a migration, takeover, or audit of AWS accounts, Kubernetes clusters, Docker images, Argo CD apps, Terraform, and CI. Produces a plain-language Confluence page and CSV inventories attached to the Jira epic. States what exists and how healthy it is, with evidence, and makes no recommendation. Use when asked to take stock of, inventory, assess, or "find out what we have" in a brownfield platform before planning work on it, or when invoked as /discovery.
version: 0.1.0
tags: [discovery, inventory, assessment, brownfield, migration]
---

# Discovery

Take stock of a platform before anyone plans changes to it. The output is the shared picture of what exists and how healthy it is. Decisions come later, from design, an ADR, and `agent-tools:planning`, so discovery makes no recommendation.

Run it once, at the start of an effort. It isn't a stage of the `agent-tools:sdlc` loop.

## Stay read-only

- Change nothing you inventory. Use read roles such as `lytxread`, and `get`, `list`, and `describe` calls, plus plans with `-lock=false`. Don't apply anything.
- Ask before escalating access. When a source needs access you don't have, record it as an unknown and move on.
- Never copy a secret value into a note, CSV, or page. Record where it lives and that it's exposed.

## Scope it

Ask, in one message, for what you can't find:

- The effort and the question it must answer, such as "what moves to the new AWS org".
- What's in scope: accounts, regions, clusters, repos, and anything explicitly out.
- The Jira epic key, and the Confluence space and parent page. Ask every time, and don't guess.

## Inventory

Start at the source of truth for each kind of item, then compare. Docs, wikis, and diagrams are leads, since they drift. [references/sources.md](references/sources.md) has the read-only commands.

| Kind                    | Source of truth                              |
| ----------------------- | -------------------------------------------- |
| Cloud resources         | The AWS account itself, plus Wiz's inventory |
| Code and who changed it | GitHub: repos, commits, PRs, CODEOWNERS      |
| Workloads               | The cluster, and Argo CD for what should run |
| Security posture        | Wiz findings, then the account               |

- **Code:** Terraform and Terragrunt, Helm and Kubernetes manifests, Argo CD `Application` manifests, Dockerfiles, and CI workflows.
- **Live:** tagged and untagged AWS resources, cluster objects, Argo CD sync state, and image registries.
- **The gap:** live resources no code manages (click-ops), code that manages nothing (dead or broken references), and drift between them.

Record every item with what manages it, who owns it, and when it last showed activity.

## Trace where things came from

A live item with no obvious code is a puzzle to piece together, not a dead end.

- **Tags first.** Read owner, team, repo, cost center, `created`, and tool tags such as `aws:cloudformation:stack-name`, `managed-by`, or Helm and Argo CD labels. Tags are claims: confirm a named person or team still exists before you call them the owner.
- **Build a timeline.** Line up the resource's create and last-modified dates, the CloudTrail event and identity that created it, such as an Atlantis role or a GitHub OIDC session, and commit and PR dates. Matching dates connect a resource to the change that made it.
- **Follow it to the code.** Search GitHub for the name, ARN, or tag values (`gh search code`), then read that repo's history around the create date.
- Record the chain of evidence, and mark each link confirmed or inferred.

## Judge whether it's in use

For each item, give one status, with evidence: **Active**, **Dormant**, **Abandoned**, or **Unknown**.

- Usage: traffic, invocations, connections, image pulls, and role or key last-used dates.
- Change: last deploy, last commit, last sync, and an archived repo.
- People: an owner who left, or a team that no longer exists.

Abandoned needs evidence from at least two of these. One quiet signal is Dormant.

## Assess

Rate each finding **High**, **Medium**, or **Low**, by what it risks for the effort, and give its evidence: a file and line, a command and its output, or a console path.

| Area          | Look for                                                                           |
| ------------- | ---------------------------------------------------------------------------------- |
| Ownership     | No owner tag, no CODEOWNERS, unknown team, an owner who left                       |
| Management    | Click-ops, drift, references to paths or resources that don't exist                |
| Versions      | Past end of life (check endoflife.date), deprecated or removed APIs, unpinned      |
| Security      | Public access, plaintext or static credentials, wildcard IAM, images with no scan  |
| Reliability   | Single replica or AZ, no backups or snapshots, no resource limits, `:latest` tags  |
| Delivery      | Unreviewed applies, automated sync with prune on a moving branch, no rollback path |
| Observability | No logs, metrics, alerts, or dashboards for the item                               |
| Dependencies  | What calls what, and what breaks if this moves                                     |

State each finding as a fact and why it matters: "Orders database keeps no backups, so a failed migration loses data." Leave out what to do about it. A finding that reads as an instruction is a recommendation.

## Risks

Findings say what's true today. Risks say what could go wrong for the effort because of them, such as "No confirmed owner for 4 resources, so no one can approve their move." Give each risk a likelihood, an impact, and the finding IDs behind it. Leave out mitigations, as they're decisions.

## Report

Write drafts to `discovery/<scope>/` in the working dir: the page as Markdown plus `inventory.csv` and `findings.csv`. They're drafts for Confluence and Jira, so don't commit them. [references/report.md](references/report.md) has the page outline and the CSV columns.

- Open with a summary a program manager can read: what was checked, the counts by rating and by status, and the three findings and risks that matter most, in plain words.
- List what you couldn't verify and why, such as no live access.
- Show the drafts and wait for the user's go-ahead before publishing.

## Publish

Once the user agrees:

1. Create the page under the parent page the user named, with the Atlassian MCP (`createConfluenceContent`). acli can't create pages.
2. Attach the CSVs to the epic with the MCP tool `uploadAttachmentToJiraIssue`. acli can't upload attachments.
3. Link the page on the epic with acli: `acli jira workitem comment create --key <EPIC> --body "Discovery: <page URL>"`.

Report the page URL, the epic, the attachments, and the counts by rating.
