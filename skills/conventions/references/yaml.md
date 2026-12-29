# YAML layout

Give each block of a YAML file room, so a reader can scan it. This covers every YAML file: manifests, values, CI workflows, and tool config. `agent-tools:ci` adds the rules for jobs and steps. Match a repo that already uses another layout.

## Rules

- Open the file with a comment that says what it configures, then a blank line.
- In a file of objects, even just one, put `---` after that blank line, right above the first object. It separates the opening comment from the object. A values file has no `---`.
- In a file with one document, put a blank line between root keys, so a lone object reads as `apiVersion` and `kind`, then `metadata`, then `spec`. Group keys that set parts of one thing into one block under one comment. Examples are `apiVersion` and `kind`, a host and its port, or the cluster's name, provider, and versions.
- In a file with several documents, such as Talos patches, each document is one block. Keep it tight, and put a blank line before each `---`.
- Comments follow `agent-tools:comments`: reasons go on their own line above the key, and only value lookups and tool directives go at the end of a line. In YAML, a lookup is a CIDR and its name, a unit such as `10485760 # 10 MiB`, or what a list item is, such as `- falco # runtime inspection`. A directive is a tag such as `# @schema required:true`.
- Leave no blank line between a comment and its key. The comment covers every key down to the next blank line.
- When a block needs several comments, break it up, so each comment sits above its own small group with a blank line before it. Inside a nested map, the first key needs no blank line.

## Headings

A file too long to see on one screen can carry headings. Write each one as `###` and a short title in sentence case:

```yaml
### Cluster

# Must match the file name, without .yaml.
clusterName: lab
kubernetesVersion: "1.34"

### Components

# Each one listed gets installed.
components:
  cilium: {}
```

- Put a blank line above and below, so the heading doesn't read as a comment on the next key. Right under a parent key, such as `repos:`, leave out the one above, because `oxfmt` removes it.
- Indent it like the keys it covers. In a file with one root key, such as `repos:` or `jobs:`, that's one level in.
- Use one heading level per file. For a group inside a group, put both in the title, such as `### Core: storage`.
- Keep detail out of the title. It goes in a comment below the heading.
- Use no dashes, boxes, or rows of `#`. `# -- Cluster --` also reads as a value's description to `helm-docs`, which can then print it in the chart's docs.
- A short file needs no headings, and neither does one whose keys already name its parts. When a file needs two levels of them, split it.
- Keep the markers a tool reads, such as Bitnami's `## @section`.

## Examples

A file with one document:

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
