# GitOps repo layout

The house layout for a repo that Argo CD deploys clusters from. One rule holds everywhere: a folder says what an app is, and a file in it says where the app runs. Use it for a repo that has no layout yet. In a repo that has one, add apps its way, and offer this layout only when the user asks.

```text
kubernetes/<cluster>/
  platform.yaml      # values for the platform chart, when there is one
  system/            # plain manifests the cluster needs: secret store, add-on secrets, apps.yaml
  apps/<app>/        # one flat folder per app
```

## Add an app

1. Create `apps/<app>/`. The folder names the Argo CD app and the Helm release.
2. Add `app.yaml` with one key, `namespace: <namespace>`. Every app has this file, whatever its type. Apps that belong together name the same namespace.
3. Add the app in the one form that fits:

| Form      | Use it when                       | The folder also holds                                                                          |
| --------- | --------------------------------- | ---------------------------------------------------------------------------------------------- |
| Helm      | Upstream publishes a chart        | `Chart.yaml` with the chart under `dependencies`, `Chart.lock`, and `values.yaml`              |
| Kustomize | Upstream publishes only manifests | `kustomization.yaml` that names the upstream at a pinned ref, plus patches                     |
| Raw       | It's your own small app           | One file per object, named for its kind, such as `service.yaml`. Argo CD skips subfolders here |

- In a Helm app, `values.yaml` nests every setting under the dependency's name. Add `templates/` only for extras, such as an ExternalSecret. Run `helm dependency update`, commit `Chart.lock`, and ignore `charts/` in Git.
- Give each object its own file, so a diff shows one object.
- Leave the Namespace object to `CreateNamespace=true`. An app that owns its Namespace deletes every volume in it when the app goes.
- In a shared namespace, start each object's name with the app's name. Apps there can mount each other's Secrets, so group only apps that may see them.
- Removing or renaming an app's folder deletes its objects. Annotate a PersistentVolumeClaim or a database with `argocd.argoproj.io/sync-options: Prune=false,Delete=false`, and ask the user before you remove or rename a folder.

## Deploy the apps with one ApplicationSet

Put a Namespace, an AppProject, and an ApplicationSet in `system/apps.yaml`. Name no tool under `source`, so Argo CD picks Helm, Kustomize, or raw manifests from the folder:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: apps
  namespace: apps
spec:
  goTemplate: true
  goTemplateOptions: [missingkey=error]
  generators:
    - git:
        repoURL: <repo-url>
        revision: main
        files:
          - path: kubernetes/<cluster>/apps/*/app.yaml
  template:
    metadata:
      name: "{{.path.basename}}"
    spec:
      project: apps
      source:
        repoURL: <repo-url>
        targetRevision: main
        path: "{{.path.path}}"
      destination:
        server: https://kubernetes.default.svc
        namespace: "{{.namespace}}"
      syncPolicy:
        automated: { prune: true, selfHeal: true }
        syncOptions: [CreateNamespace=true, ServerSideApply=true]
```

- **A namespace for the app records.** The ApplicationSet and its Applications live in `apps`, apart from the platform's in `argocd`. An ApplicationSet overwrites an Application that has the same name in its own namespace, so in `argocd` a folder named `cilium` would take over the platform's Cilium. Turn this on in the Argo CD chart: set `application.namespaces` and `applicationsetcontroller.namespaces` to `apps` and `applicationsetcontroller.enable.scm.providers` to `false` under `configs.params`, and set `applicationSet.allowAnyNamespace` to `true`.
- **An AppProject that protects the platform.** It lives in `argocd` with `sourceNamespaces: [apps]` and this repo as its only source. Deny each platform namespace with a `"!<namespace>"` destination, `apps` and `argocd` included, then allow `"*"`. Allow only `Namespace` as a cluster-wide kind, and add others when an app needs them.
- **Protection from a lost file.** Annotate all three objects with `Prune=false,Delete=false`, so losing `apps.yaml` from Git leaves the apps running.

## Keep the parent app out of `apps/`

The app that syncs `system/` must not read `apps/` as plain manifests. Point it at `system/`. When it has to point at the cluster folder, because a platform chart sets its path, commit `kubernetes/<cluster>/.argocd-source.yaml`:

```yaml
directory:
  include: "system/**"
```

Argo CD merges this file in when it renders, so the Application's spec doesn't show it. Say so in the README.

## Enforce it

Argo CD ignores a misplaced file with no error, so check the layout in one script that both the commit hook and CI run. Each message names where the file belongs. Reject:

- Anything in the cluster folder besides the entries in the layout, and loose files in `apps/`
- An app with no `app.yaml`, with two forms at once, or that doesn't render
- A `system/` or raw app document with no `apiVersion`, `kind`, or name, because Argo CD prunes the object it used to hold
- A Namespace in any app's render, and a committed Secret anywhere
- A platform namespace that the AppProject doesn't deny. Compare its list with the namespaces the platform renders

Keep Helm `templates/` out of YAML linters and formatters, because they aren't YAML until they render.
