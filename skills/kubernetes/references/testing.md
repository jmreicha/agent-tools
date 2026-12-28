# Testing

Each tier proves something the tiers before it can't, and costs more to run. Write a test at the fastest tier that can prove it. Keep tests that need Docker or a cluster in their own folder, such as `tests/slow/`. The fast suite then stays fast, and CI can run the slow one as a separate job.

## Fixtures

A fixture is a values file for one cluster shape, such as a minimal cluster, everything enabled, or a cloud provider's defaults. Each fixture names its `kubernetesVersion`. Every tier from render on runs once per fixture, and checks each fixture against its own version.

Add a fixture when a new option changes what renders. A shape no fixture renders is a shape no tier checks.

Make a missing fixture fail a check, so nobody has to remember to add one:

- List the `kind:` values in the templates, and fail when no fixture renders one of them.
- Run each complete values example in the docs through the same tiers as the fixtures. Tag those code blocks, so a script can find them. A docs example then can't drift from the chart.
- Keep the cases that policy must deny in their own fixture, and leave that fixture out of the tiers that must pass.

## Unit

[helm-unittest](https://github.com/helm-unittest/helm-unittest) renders templates with set values and asserts on the result.

- Test one behavior per test: an option on, an option off, an override.
- Use snapshots for large, stable output, and review every snapshot change in the diff as you would a code change.
- Add a `values.schema.json`, and test that a bad value fails to render. A typo in a values key then fails at render time, not as a silently ignored key.
- Write expected values as literals. A test that imports its expected list from the code it checks changes along with the code, so it never fails.
- When suites live outside the chart, pass each one by absolute path, because helm-unittest resolves `-f` inside the chart.

## Policy

House rules, such as required limits, labels, or allowed registries, live in rego and run with [conftest](https://www.conftest.dev).

- Every `deny` rule has a `_test.rego` beside it, with one input the rule denies and one it allows. Run them with `conftest verify`.
- Every `deny` message names the object and the field, so a failure says what to fix.
- Pass `--all-namespaces` when rules live in packages other than `main`. Without it, conftest runs none of those rules, and passes.
- Merge the base and overlay values into one document with `yq` before the check. `--combine` doesn't merge. It hands the rules an array of files, so a rule on `input.<key>` matches nothing, and passes.
- Keep one real values file that breaks every rule. Fail unless the number of denies equals the number of `deny` rules. A renamed values key then can't silently turn a rule off. A `_test.rego` with its own input misses that, because its input doesn't change with the values.
- Lint rego with [regal](https://github.com/StyraInc/regal) when the repo pins it.

## Render

Render every fixture with the deployer's Helm and Kustomize versions, then check the output:

- [kubeconform](https://github.com/yannh/kubeconform) with `-strict` and `-kubernetes-version` set to the fixture's version. Point `-schema-location` at the [CRD catalog](https://github.com/datreeio/CRDs-catalog) as well as the default, pinned to a commit, so custom resources get checked, not skipped. A repo on kubeval should move to kubeconform: kubeval is no longer maintained, and its schemas miss newer Kubernetes versions. Suggest the swap, and make it when the user agrees.
- [pluto](https://github.com/FairwindsOps/pluto) `detect-files` with `--target-versions k8s=v<version>`, which fails on deprecated and removed APIs. Run it again in report-only mode against the next minor version.
- [kube-score](https://github.com/zegl/kube-score), with any check the repo turns off named and explained.

Blind spot: these check each object against a schema. They don't see rules the apiserver enforces in code, such as a selector that must match its pod labels.

## Scan

`kubeconform` passes a role that allows everything, because it's valid YAML. [Trivy](https://trivy.dev) flags it, and it's the scanner `agent-tools:terraform` uses too. Scan the same renders, one file per fixture:

```bash
trivy config --exit-code 1 --severity HIGH,CRITICAL --ignorefile .trivyignore.yaml <render-dir>
```

- Always pass `--exit-code 1`. Without it, Trivy prints critical findings and exits 0, so the check never fails.
- Scan renders, not the chart. A chart scan uses the default values, so it misses everything a fixture turns on.
- Fix high and critical findings. Put a deliberate exception in `.trivyignore.yaml`, with the narrowest path and a reason:

```yaml
# Trivy findings we accept, and why.

misconfigurations:
  - id: KSV-0046
    paths:
      - prod.yaml
    statement: The backup operator restores every kind of object.
```

- Pass `--ignorefile`, because Trivy loads only `.trivyignore` by itself. Write each path relative to the folder you scan.
- Don't use the inline `#trivy:ignore:` comments that work in Terraform. Trivy doesn't support them in plain manifests, and in charts only on some blocks, such as a container.
- Commit a manifest that must fail, such as a ClusterRole with `*` for its verbs and resources, and test that the scan rejects it.
- A repo already on kubescape, Checkov, or another scanner keeps it. Don't add a second one.

Blind spot: a scan sees what the repo renders, not what runs. For an audit of a live cluster that the user names, run [kubescape](https://kubescape.io) from the CLI, with `kubescape scan framework nsa --kube-context <context> --keep-local`. Don't install its operator or pass `--host-scan`.

## Integrity

Schema checks see one object at a time. Bugs between objects need a test that reads the whole render and checks that:

- Service, PodDisruptionBudget, and topology spread selectors match only the pods they're meant for. A PodDisruptionBudget that also matches CronJob pods can block every node drain.
- Autoscaler targets, route backends, and Service `targetPort` values point at something that exists.
- ConfigMap, Secret, and ServiceAccount references resolve, and so do ConfigMap keys. Keep a list of the secrets that come from outside the chart, so the test doesn't flag them.

Most of these bugs show up only when two features are on together, and every combination of 30 features is too many to render. Render a pairwise set instead: each pair of features appears in all four on and off states. About ten renders cover 30 features. Read the feature list from `values.schema.json`. Fail when a feature has no "on" values in the test's catalog, so a new feature can't skip the test.

## API

Send every rendered object to a real kube-apiserver of the fixture's version with a server-side dry-run. [kwok](https://kwok.sigs.k8s.io) runs the apiserver with no nodes or kubelets, so a cluster starts in seconds:

```bash
trap 'kwokctl delete cluster --name "$name" >/dev/null 2>&1 || true' EXIT
KWOK_KUBE_VERSION="v$minor.0" kwokctl create cluster --name "$name" --runtime docker \
  --kubeconfig "$kc" --wait 3m
kubectl --kubeconfig "$kc" apply --server-side --dry-run=server -f rendered.yaml
```

- Start one cluster per target version, and name it so it can't collide with a real one, such as `verify-1-34`.
- Fill in a namespace for objects that have none, the way the deployer would. Argo CD uses the destination namespace of the `Application`.
- When the cluster fails to start, fail the tier. Never report it as skipped.
- Prove the tier works with a bad case and a good case, such as a Deployment whose selector doesn't match its labels, and one where it does.

Blind spots: kwok runs no pods, so admission webhooks never run, and kinds whose CRDs an operator creates at runtime get `no matches for kind`. Filter only that error, and leave those kinds to the render tier and e2e.

kwok can also fake thousands of nodes and pods, to test scheduling, quotas, or a controller at scale without kind. Reach for it when the change is about scheduling or scale.

## Risk

Render the base commit and the working tree with the same renderer, then diff the two renders object by object.

- Render the base from `git archive <base>` into a temporary directory, with today's render script and tool versions, so only the chart and fixtures differ.
- Report every added, changed, and removed object.
- Fail on a removed object, a changed kind or namespace, and a change to an immutable field, unless the change says it means it.

A chart that other repos pin needs two more checks:

- **Upgrade:** render the last release tag and the working tree with the same values, across the fixtures and the pairwise combinations. Fail on any rename or immutable field change. List deliberate breaks in a file named for that release tag, so the list expires at the next release.
- **Recreate snapshot:** change each value in turn, and record which values rename an object or change an immutable field. Commit the list, and fail when it changes. A reviewer then sees when a harmless value starts to force a recreate.

## E2e

Install onto a [kind](https://kind.sigs.k8s.io) cluster for what only running pods prove: webhooks, operators reconciling, storage, networking, and backup and restore.

- Keep one journey per critical flow, such as "install, plug in an app, back it up, restore it".
- Pin every call to the kind context. A `kubectl` shell function with `--context`, exported, also covers scripts the test calls that use plain `kubectl`.
- Pin the node image to the fixture's Kubernetes version.
- Offer a flag that keeps the cluster and reuses it on the next run, for fast iteration. Delete it by default.

## Test the tests

Run these by hand, such as before a release. They're slow, and their results vary from run to run:

- **Fuzz:** generate values from `values.schema.json`. Check that any value that passes the schema and policy also renders, with valid names and string labels. Turn each real failure into a normal test, and tighten the schema to reject that input.
- **Mutation:** when the logic is in code, such as a Crossplane function, change the code with a tool such as mutmut. A change that no test notices is a missing assertion. Tests that compare whole objects notice far more changes than tests that check single fields.

Every check needs one input it must reject, to prove it can fail. In CI, a hook that runs only on matching paths needs a test that its pattern covers its inputs. Otherwise the hook skips the change that breaks it.

## Local gate

Run the fast tiers from `.pre-commit-config.yaml`, following [the local gate rules](../../conventions/references/pre-commit.md). Use the hook a tool publishes when it has one, pinned to a release:

```yaml
- repo: https://github.com/norwoodj/helm-docs
  rev: v<version>
  hooks:
    - id: helm-docs
      name: generate chart docs (helm-docs)
      priority: 0

- repo: https://github.com/losisin/helm-values-schema-json
  rev: v<version>
  hooks:
    - id: helm-schema
      name: generate values schema (helm-schema)
      files: (^|/)values\.yaml$
      priority: 0

- repo: https://github.com/StyraInc/regal
  rev: v<version>
  hooks:
    - id: regal-lint-use-path
      name: lint policies (regal)
      priority: 10

- repo: https://github.com/open-policy-agent/conftest
  rev: v<version>
  hooks:
    - id: conftest-verify
      name: test policies (conftest)
      files: \.rego$
      priority: 20
```

- Take only the hooks whose tool the repo uses. `helm-docs`, `helm-schema`, and `regal-lint-use-path` call the tool on `PATH`, so pin it in `mise.toml`. `conftest-verify` builds its own copy from the `rev`, so keep that the same as the version in `mise.toml`.
- Trivy, kubeconform, pluto, kube-score, and kubescape publish no hook. Run them through one local hook that renders every fixture once and checks the result, so no tool renders for itself:

```yaml
- repo: local
  hooks:
    - id: check-renders
      name: check rendered manifests (kubeconform, trivy)
      entry: mise exec helm kubeconform trivy -- script/check-renders
      language: system
      files: ^(charts/|tests/fixtures/|\.trivyignore\.yaml$)
      pass_filenames: false
      priority: 20
```

- When the renders take more than about 5 seconds, move that hook to `stages: [manual]`, and CI still runs it.
