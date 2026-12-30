---
name: labels
description: Which tags, labels, annotations, and telemetry attributes to set, and what to name them. Uses the keys, case, and values the repo or organization already has, and falls back to the house keys (tier, category, env, service, owner, cost-center, provisioner, repo) only in greenfield work. Covers AWS tags, GCP labels, Kubernetes labels, Docker and OCI image labels, OpenTelemetry semantic conventions, and Prometheus and log labels. Use when tagging or labeling infrastructure, choosing tag keys or a tagging policy, setting up cost allocation, adding LABEL to a Dockerfile, naming OpenTelemetry resource or span attributes, or adding a metric or log label. Load it alongside the terraform or kubernetes skill, which own how to apply them.
version: 0.1.0
tags: [tagging, labels, opentelemetry, cost, infrastructure]
---

# Labels

Label a thing so a stranger can answer four questions from the resource alone: what is it, who owns it, what does it cost, and which file do I edit to change it? "Label" here covers tags, labels, annotations, and attributes.

## Use the existing convention first

**An existing convention wins over everything on this page.** The house keys are for greenfield work only, where nothing is labeled yet. Look before you choose any key:

```bash
rg --hidden --glob '!{node_modules,.git}' 'default_tags|default_labels|commonLabels|podLabels|org\.opencontainers|OTEL_RESOURCE_ATTRIBUTES|service\.name|cost.?center|tags\s*='
```

Then check the repo's docs and policies for a tagging standard, and a sibling repo or the deployed resources when you can read them.

- **There is a convention:** use its keys, case, separators, and values exactly, such as `CostCenter` and `prod`. Leave out house keys it doesn't have. When one would help, suggest it in your report instead of adding it.
- **There are several:** follow the one that the nearest code uses, and report the conflict.
- **It has a real problem**, such as a deprecated OpenTelemetry name: fix it only when asked. A rename is its own change, because queries, alerts, budgets, and policies select by the old key.
- **There is none:** use the house keys.

## House keys, for greenfield only

| Key           | Answers                      | Example values                                                                      |
| ------------- | ---------------------------- | ----------------------------------------------------------------------------------- |
| `tier`        | Platform or product?         | `infra`, `app`                                                                      |
| `category`    | What kind of thing?          | `storage`, `compute`, `security`, `networking`, `observability`, `data`, `system`   |
| `env`         | Which environment?           | `production`, `staging`, `development`, `test`                                      |
| `service`     | Which service is it part of? | `checkout`                                                                          |
| `owner`       | Which team answers for it?   | `payments`, a team and never a person                                               |
| `cost-center` | Who pays?                    | Only when finance uses one                                                          |
| `provisioner` | What creates it?             | `terraform`, `argocd`, `crossplane`, `manual`                                       |
| `repo`        | Which file do I edit?        | The repo and path to the config, such as `infra-live/production/us-west-2/checkout` |

- Set `tier`, `env`, `provisioner`, and `repo` on everything. Add the others where they have an answer.
- Take each value from the repo or the user. Ask who the owner or cost center is when neither says, because a wrong owner is worse than a missing one.
- Give each key a short, closed list of values in one place, such as a Terraform `validation` or a schema, so `prod` and `production` can't both exist.
- Point `repo` at the file a person edits, not at the module or chart it calls.

### Dashes for names, slashes for paths

This is the AWS convention, and every platform follows it as far as it can:

- **Dashes** in keys and in ordinary values: `cost-center`, `backup-schedule`, `owner: data-platform`.
- **Slashes** only between the levels of a path, broadest first: `repo: infra-live/production/us-west-2/checkout`.

Where a platform rejects slashes, write the path with the next separator that works:

1. **Dots:** Kubernetes labels. `infra-live.production.us-west-2.checkout`
2. **Dashes:** GCP labels, which reject dots too. `infra-live-production-us-west-2-checkout`

Some platforms have their own style for keys, and it wins there: dots for OpenTelemetry names and Docker label keys, underscores for Prometheus label names, and the `example.com/` prefix on a shared Kubernetes key.

## Translate per platform

Whichever keys you use, keep them the same everywhere, and change only what the platform rejects. Read the reference for each platform you touch before you write labels for it:

| Platform                    | Keys                            | `repo` value                             | Read                                                 |
| --------------------------- | ------------------------------- | ---------------------------------------- | ---------------------------------------------------- |
| AWS                         | Dashes                          | Path with slashes                        | [references/cloud.md](references/cloud.md)           |
| GCP                         | Dashes, and lowercase only      | Path with dashes                         | [references/cloud.md](references/cloud.md)           |
| Kubernetes, Helm, Argo CD   | Dashes                          | Dotted path, up to 63 characters         | [references/kubernetes.md](references/kubernetes.md) |
| Docker and OCI images       | Dots, from a reverse DNS prefix | `org.opencontainers.image.source`, a URL | [references/images.md](references/images.md)         |
| OpenTelemetry               | Dots                            | `vcs.repository.url.full`, a URL         | [references/telemetry.md](references/telemetry.md)   |
| Prometheus, and log streams | Underscores                     | Leave it out                             | [references/telemetry.md](references/telemetry.md)   |

## Rules for every platform

- **Set them once, at the top.** Use the provider, chart, or build setting that reaches everything. A label copied onto each resource gets missed on the next one.
- **Look before you relabel.** Some labels are part of an identity: Kubernetes selectors, Prometheus series, and log streams. Changing one there recreates, disconnects, or splits the thing. Others restart it: a changed pod label rolls every pod. Say which happens.
- **Keep values public and stable.** Labels show up in bills, logs, and metrics that many people read. Keep secrets, names of people, and email addresses out. Keep timestamps and commit SHAs out too, except on images and in telemetry, because they change on every deploy.
- **Leave reserved prefixes alone**, such as `aws:`, `kubernetes.io/`, `com.docker.`, and `otel.`.

## Check

1. Diff the plan or render. Every change is a label, and nothing is replaced. Name what restarts.
2. List what still lacks the labels, and why. Prove coverage with a query or a policy test, not by reading the code: a setting that sounds global often skips something.
3. Add a check that fails on a missing key where the repo has a policy tier, such as conftest or tflint.

Report the keys and their values, what they can't reach, what restarts or changes identity, and any owner or cost center the user still has to name.
