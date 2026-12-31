<!-- vale Google.Headings = NO -->

# GitOps

<!-- vale Google.Headings = YES -->

<!-- Several traps adapted from LukasNiessen/kubernetes-skill (MIT). -->

A GitOps controller, such as Argo CD or Flux, applies whatever Git renders, on every merge. A mistake in an overlay or a sync setting reaches the cluster with no human step in between, so check these before the merge.

## Kustomize

- `commonLabels`, and `labels` with `includeSelectors: true`, add labels to selectors as well as metadata. A selector is immutable on a Deployment, StatefulSet, DaemonSet, or Job, so adding one of these to an existing overlay fails the sync, or forces a delete and recreate. Use `labels` without `includeSelectors` to label resources that already exist.
- A `configMapGenerator` or `secretGenerator` adds a hash of the content to the name. Reference the generated object by its base name in the same kustomization, so Kustomize rewrites the reference. A name typed into another kustomization doesn't get rewritten, and points at nothing.
- In an overlay, a generator with the same name as the base's needs `behavior: merge` or `behavior: replace`. Without it, the build fails on a duplicate name. The name and namespace must match the base exactly, because generators run before the namespace transformer.
- Use `resources:` for bases, and `labels:` for labels. `bases:` and `commonLabels:` are deprecated.

## Argo CD

- Sync waves order resources within one app's sync. They don't order separate apps. To order apps, put the waves on the `Application` objects in an app of apps.
- Since Argo CD 1.8, an `Application` has no health check of its own, so an app of apps moves to the next wave without waiting for the child apps. Restore the check with the `resource.customizations.health.argoproj.io_Application` entry in `argocd-cm`, per the [health docs](https://argo-cd.readthedocs.io/en/stable/operator-manual/health/).
- An ApplicationSet overwrites an existing Application that has the same name in its namespace. Generate apps into a namespace of their own, as in [the house layout](gitops-layout.md#deploy-the-apps-with-one-applicationset).
- Two generated apps with one name stop the ApplicationSet from updating any app. Name apps from something unique, such as a flat folder.
- Hooks run again on every sync. Write each hook so a second run does no harm, such as a migration that skips steps already applied.
- Keep each `ignoreDifferences` entry to one field on one kind. A broad entry hides the drift that sync exists to fix.

## Flux

- A Flux `Kustomization` is a custom resource that points at a path in Git. It isn't the `kustomization.yaml` file inside that path, though it builds that file.
- Order Flux objects with `dependsOn`. Without it, Flux applies them in parallel.

## Secrets

GitOps needs every object in Git, and that includes secrets. Commit only encrypted or referenced secrets, such as SOPS files, Sealed Secrets, or External Secrets objects.
