---
name: kubernetes
description: House standard for Kubernetes manifests, Helm charts, Kustomize, Argo CD apps, and Crossplane, built around the ways cluster changes go wrong, such as removed APIs, objects the apiserver rejects, silent delete-and-recreate, and commands run against the wrong cluster. Matches the repo's existing tools and test tiers first. Use whenever writing, changing, reviewing, or testing Kubernetes YAML, Helm charts or values, Kustomize overlays, Argo CD apps, CRDs, admission policies (conftest, OPA, Kyverno), or Crossplane compositions, XRDs, XRs, and the Python, KCL, or Go functions that compose managed resources, upgrading Kubernetes or a chart, or setting up cluster checks such as helm-unittest, kubeconform, pluto, kwok, or kind e2e.
version: 0.3.0
tags: [infrastructure, kubernetes, helm, kustomize, argocd, crossplane]
---

# Kubernetes

Write cluster changes whose render a reviewer can trust. A reviewer reads templates and values. The cluster gets the render. The costly bugs live in that gap: a render that looks fine in the diff and that the apiserver rejects, or that deletes and recreates something. Every rule here closes part of the gap.

## Reviewing a change

When asked to review a PR, a branch, or a diff, invoke `agent-tools:review` with the Skill tool first. It grades merge risk and proves each finding. This skill supplies the Kubernetes rules it checks against.

## Match the repo first

Find what the repo already does before you write anything:

```bash
{ git ls-files 2>/dev/null || find . -type f; } | rg '(^|/)(Chart\.yaml|values[^/]*\.ya?ml|kustomization\.ya?ml|values\.schema\.json)$|_test\.(yaml|rego)$|\.rego$|\.bats$|(^|/)(kind|kwok)[^/]*\.ya?ml$|mise\.toml$|\.github/workflows/'
```

- Use the repo's renderer, at the version its deployer uses. When Argo CD or Flux renders, pin `helm` and `kustomize` to the versions that ship inside it, and bump them with it.
- Use the repo's test tiers and wrapper scripts, such as `scripts/verify-*` or `script/test`. Add a tier only when the change needs proof no existing tier gives.
- Read the target Kubernetes version from the repo, such as a `kubernetesVersion` in values or fixtures, and check against it. A repo that targets several versions checks each one.
- Write no field from memory. Check it with `kubectl explain <kind>.<field> --api-version=<group/version>` against a cluster of the target version, or the chart's `values.yaml` and `values.schema.json`. Look up a chart, operator, or CRD with `ctx7` first.
- An XRD, a `Composition`, or code that builds managed resources means Crossplane. Follow [references/crossplane.md](references/crossplane.md).
- A repo with values files but no chart deploys on a shared chart. Follow [references/apps.md](references/apps.md).
- Kustomize overlays, or Argo CD or Flux apps, have traps of their own. Follow [references/gitops.md](references/gitops.md).

## Lay out YAML in blocks

Give each block of a YAML file room, so a reader can scan it. This covers manifests, values, and config files such as Talos patches. Match a repo that already uses another layout.

- Open the file with a comment that says what it configures, then a blank line.
- In a file of objects, even just one, put `---` after that blank line, right above the first object. It separates the opening comment from the object. A values file has no `---`.
- In a file with one document, put a blank line between root keys, so a lone object reads as `apiVersion` and `kind`, then `metadata`, then `spec`. Group keys that set parts of one thing into one block under one comment. Examples are `apiVersion` and `kind`, a host and its port, or the cluster's name, provider, and versions.
- In a file with several documents, such as Talos patches, each document is one block. Keep it tight, and put a blank line before each `---`.
- Comments follow `agent-tools:comments`: reasons go on their own line above the key, and only value lookups and tool directives go at the end of a line. In YAML, a lookup is a CIDR and its name, a unit such as `10485760 # 10 MiB`, or what a list item is, such as `- falco # runtime inspection`. A directive is a tag such as `# @schema required:true`.
- Leave no blank line between a comment and its key. The comment covers every key down to the next blank line.
- When a block needs several comments, break it up, so each comment sits above its own small group with a blank line before it. Inside a nested map, the first key needs no blank line.

```yaml
# Values for the lab cluster: the core layer only. Apply with scripts/bootstrap lab.

# The cluster, and the platform release it runs.
clusterName: lab
kubernetesVersion: "1.34"
gitRevision: v2.1.0

# Every node serves the API locally, so the CNI needs no load balancer for it.
apiServerHost: localhost
apiServerPort: 7445

secretRefs:
  # Credentials file and token for the secret store.
  storeCredentials: lab/store-credentials
  storeToken: lab/store-token

  # Read-only, because Argo CD only pulls from the repo.
  repoToken: lab/repo-token

allowedCIDRs:
  - 192.168.10.0/24 # home LAN
  - 100.64.0.0/10 # Tailscale
```

A manifest with one object:

```yaml
# Lets the add-ons in this folder read secrets from the shared store.

---
apiVersion: external-secrets.io/v1
kind: ClusterSecretStore

metadata:
  name: shared

spec:
  provider:
    kubernetes:
      remoteNamespace: secrets
```

## Never surprise the cluster

Before you change anything that exists, decide what the render should change. Then make the code produce exactly that render.

| Failure                 | Rule                                                                                                                                                                                                                                                                                                                                               |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Removed API             | Check every render against each target version with pluto. Look one minor version ahead in report-only mode, so the next upgrade has no surprises.                                                                                                                                                                                                 |
| Rejected object         | A schema check passes objects the apiserver rejects, such as a selector that doesn't match its pod labels. Send every render to a kube-apiserver of the target version with a server-side dry-run.                                                                                                                                                 |
| Identity churn          | A renamed resource, release, or namespace is a delete and a create. So is a change to an immutable field, such as a Deployment's selector or a StatefulSet's `volumeClaimTemplates`. Kustomize's `commonLabels`, or `labels` with `includeSelectors`, changes selectors too. Diff the base render against the new one, and name every such change. |
| Pruned objects          | An automated sync with prune deletes every object that Git no longer renders. Turn prune on only when each object has one owning app, and name every object the change stops rendering.                                                                                                                                                            |
| Wrong cluster           | Every `kubectl` and `helm` call in scripts and tests names its `--context` or `--kubeconfig`. A test cluster gets a name no real cluster uses.                                                                                                                                                                                                     |
| Renderer drift          | A render made with a different Helm or Kustomize version than the deployer's is a different render. Pin both, as in [Match the repo first](#match-the-repo-first).                                                                                                                                                                                 |
| Secrets in the manifest | Never put a secret value in values, manifests, or fixtures. Reference it through the repo's secret path, such as External Secrets, Sealed Secrets, or SOPS.                                                                                                                                                                                        |

## Leave the apply to a human

- Change only clusters you created for the test, such as a kind or kwok cluster, and delete them on exit. Never run `kubectl apply`, `delete`, `patch`, or `scale`, `helm install`, `upgrade`, or `uninstall`, or `argocd app sync` against any other cluster.
- A server-side dry-run against a real cluster still runs its admission webhooks. So does `kubectl diff`. Run either one only when the user names that cluster.
- Without Docker for kwok or kind, stop at the render tier, and say the API tier didn't run.

## Test at the fastest tier that proves it

| What you're proving                                               | Tier                                                          |
| ----------------------------------------------------------------- | ------------------------------------------------------------- |
| Templates, conditionals, and defaults render what values ask for  | Unit: helm-unittest, and a `values.schema.json`               |
| House rules, such as limits, labels, and allowed registries       | Policy: conftest with tested rego                             |
| Schema, deprecated or removed APIs, and best practice             | Render: kubeconform with CRD schemas, pluto, and kube-score   |
| Selectors, references, and ports line up across objects           | Integrity: a test over pairwise feature combinations          |
| What only the apiserver rejects: selectors, CEL rules, defaulting | API: server-side dry-run against kwok, one per target version |
| Deletes, recreates, and immutable field changes                   | Risk: diff the base render against the new one                |
| Webhooks, operators reconciling, storage, and backup and restore  | E2e: a kind cluster, one journey per critical flow            |

Write the failing test first with `agent-tools:testing`. When you add or fix a check, commit an input it must reject, such as a fixture with a bad manifest. Add a test that fails unless the check rejects that input. A check that silently stops running passes everything, and nothing else notices. Each tier has blind spots, and [references/testing.md](references/testing.md) lists them with the setup for each tier. Test a script that calls `kubectl` or `helm` with stubs, per `agent-tools:conventions`. Never stub the apiserver to check a manifest. Use the API tier instead.

## Check

Run these on what you changed, in order. Use the repo's own wrappers when it has them. Skip a tool that isn't installed, and say so.

1. Unit and policy tests, such as `helm unittest` and `conftest verify`
2. The render tier for every fixture
3. The integrity test, when the change adds a workload, selector, or reference
4. The API tier, when Docker is available
5. The risk diff against the base branch
6. E2e, when the change touches what only e2e proves, and the user agrees to the run time

## Report

- The target Kubernetes versions, and the Helm and Kustomize versions you rendered with.
- The risk summary: objects added, changed, and removed, and every delete-and-create or immutable field change, by kind and name. Say "risk diff not run" and why, when it didn't run.
- Each tier, and whether it passed, failed, or was skipped and why.
- What each tier that ran still can't catch, such as admission webhooks for the API tier. A pass doesn't mean the cluster accepts everything.
- What the human must do next, such as "sync the app in staging first".
- The rollback path, such as reverting the commit so the deployer syncs the old render. Say when a rollback can't undo the change, such as a deleted volume.
