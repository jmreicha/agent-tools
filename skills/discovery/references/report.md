# Discovery report

The page is for readers outside the team, such as program managers and stakeholders. Explain each technical term the first time it appears, or replace it with plain words.

## Page outline

```markdown
# Discovery: <scope>

## Summary

<What was checked, when, and with what access. Counts by rating. The three findings that matter most, one sentence each.>

## Scope

<Accounts, regions, clusters, and repos checked, and what was out of scope.>

## Inventory

<A table of counts by type and by what manages it. The full list is inventory.csv on <EPIC>.>

## Findings

<Items with no confirmed source get their evidence chain: tags, dates, and the repo or change they point to, each marked confirmed or inferred.>

| ID  | Rating | Area | Finding | Evidence |
| --- | ------ | ---- | ------- | -------- |

## Risks

| ID  | Risk | Likelihood | Impact | Findings |
| --- | ---- | ---------- | ------ | -------- |

## Not verified

<What you couldn't check, and why, such as no live access to the cluster.>

## Sources

<Repos and commits, accounts, clusters, and the date of each check.>
```

No Recommendations or Next steps section. When readers ask what to do, point them at the epic.

## `inventory.csv`

One row per item, from code or live:

```csv
id,type,name,location,managed_by,owner,version,status,activity,last_activity,created,source,finding_ids
I-001,aws_db_instance,orders,us-west-2,terraform,payments (tag),postgres 11.22,code and live,Active,2026-12-01,2021-04-09,terraform/main.tf,F-003;F-004
```

- `managed_by`: `terraform`, `terragrunt`, `argocd`, `helm`, `manual`, or `unknown`.
- `status`: `code and live`, `code only`, `live only`, or `drift`.
- `owner`: the team or person, with where it came from, such as `(tag)` or `(CODEOWNERS)`, or `unknown`.
- `activity`: `Active`, `Dormant`, `Abandoned`, or `Unknown`. `last_activity` is the newest usage or change date found.

## `findings.csv`

```csv
id,rating,area,finding,evidence,item_ids,verified
F-003,High,Reliability,Orders database keeps no backups,terraform/main.tf:19,I-001,code only
```

`verified` says whether the finding was confirmed live, or from code only.
