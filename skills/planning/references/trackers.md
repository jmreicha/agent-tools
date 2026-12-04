# Jira and GitHub Issues

The sections come from the Issue outline in `agent-tools:docs`. This page says where each one goes in each tracker.

| Piece       | Jira                                                                                            | GitHub Issues                                                              |
| ----------- | ----------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| Hierarchy   | Epic, then story or task, then sub-task, through the `parent` field                             | Parent issue and sub-issues: `gh issue create --parent <n>`                |
| Order       | Issue links: "blocks" and "is blocked by"                                                       | `gh issue create --blocked-by <n>` or `--blocking <n>`                     |
| Why         | `## Why` in the description, and the board's justification field when it has one                | `## Why` in the body                                                       |
| Done when   | The board's acceptance criteria field when it has one, else `## Done when`                      | `## Done when` as a task list (`- [ ]`), so progress shows on the parent   |
| Type        | The issue type: Story, Task, Bug, Sub-task                                                      | `--type <name>` when the org defines issue types, else a label             |
| References  | Keys link automatically (`PROJ-123`). Put the key in the branch name or PR title to link the PR | `#123` or `owner/repo#123`. The PR body says `Closes #123`                 |
| Formatting  | Markdown converts to Jira's rich text. Use headings, bullets, and code. No checkboxes           | GitHub Flavored Markdown, including task lists                             |
| Attachments | Link the repo path or Confluence page. Attach an exported image only when it must render inline | `gh issue create --attach ./diagram.png#<alt text>` renders it in the body |

## Jira

- Custom field IDs differ per site, such as acceptance criteria or business justification. Look them up with `getJiraIssue` and `includeEditableFields`, or the team config. Don't guess an ID.
- When the board has a justification field, put a one-sentence Why there and the full Why in the description. Readers of either one get the reason.
- When the board has an acceptance criteria field, put Done when there and leave it out of the description, so it has one home.
- Sub-tasks can't have children. When a child needs its own children, make the parent an epic and the children stories or tasks.
- Create tickets through the team's intake or Jira skill when one exists. It knows the board's required fields.
- Create the parent first, then the children in dependency order, then add the issue links.

## GitHub Issues

- There are no custom fields. Every section lives in the body. Write it to a file and pass `--body-file`, so quoting survives.

- Create the parent first, then each child with `--parent` and `--blocked-by`, in dependency order so the numbers exist:

  ```bash
  parent=$(gh issue create --title "Log pipeline upgrade" --body-file parent.md | grep -oE '[0-9]+$')
  collector=$(gh issue create --title "Log pipeline 1: collector on v0.120" --body-file 1.md --parent "$parent" | grep -oE '[0-9]+$')
  gh issue create --title "Log pipeline 2: drop the sidecar agents" --body-file 2.md \
    --parent "$parent" --blocked-by "$collector"
  ```

- Fix links on existing issues with `gh issue edit <n> --add-sub-issue`, `--add-blocked-by`, or `--parent`.

- Use a milestone for a date, and a project for a board view. Neither replaces the parent issue.
