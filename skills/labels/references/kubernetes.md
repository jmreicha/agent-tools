# Kubernetes, Helm, and Argo CD

The `agent-tools:kubernetes` skill owns how to change manifests safely. This page covers which labels to set, and where.

## Keys and values

- **Limits:** a value has up to 63 letters, digits, `-`, `_`, and `.`, and starts and ends with a letter or digit. It has to be a string, so quote numbers and `true`.
- **Style:** dashes in keys and values. In a key, a slash is only for the domain prefix, such as `example.com/backup-schedule`.
- **`repo`:** the dotted path, such as `infra-live.clusters.homelab.platform.yaml`. When it's too long, drop folders from the front, because the end names the file. Put the exact URL in an annotation, which takes any text.
- Keep the shared `app.kubernetes.io/` labels (`name`, `instance`, `version`, `component`, `part-of`, `managed-by`) as the chart sets them. Selectors and dashboards use them, and OpenTelemetry can read the service name from them.
- Avoid plain keys that charts select pods by, such as `app`, `component`, `name`, `release`, and `type`. Overwriting one cuts pods off from their Service.

## Where to set them

- **Pods.** Cost, metrics, and log tools read pod labels. A label on the Deployment alone doesn't reach its pods.
- **Namespaces**, as the fallback for charts that can't label pods. Leave out a key that would differ between the components in it, or two owners fight over the value.
- **Argo CD Applications**, so people can filter by them in the UI.

Never in a selector or `volumeClaimTemplates`. Both are immutable, so the next label change fails the sync.

## Through a Helm chart

Helm has no setting that labels everything, and each chart names its own: `commonLabels`, `global.additionalLabels`, `customLabels`, `podLabels`, and more. The name doesn't tell you what it reaches. Some `commonLabels` skip the pods, and some charts document a `podLabels` that no template reads.

Measure it instead:

1. Render the chart with a probe label at each candidate path, such as `--set commonLabels.probe=x`.
2. Check that the probe is on every pod template, and in no selector or `volumeClaimTemplates`.
3. Pick the fewest paths that cover everything. When two paths write the same object, some charts emit the key twice, which a strict schema check rejects.
4. Look at the custom resources too. An operator's pods take labels from its resource, such as `podMetadata`.

Then keep it true with a policy test over the render that fails on a pod without the labels.

## What a change costs

Changing a pod label restarts every pod that carries it. A label shared by the whole cluster restarts everything at once, storage and the CNI included, so batch label changes with an upgrade.
