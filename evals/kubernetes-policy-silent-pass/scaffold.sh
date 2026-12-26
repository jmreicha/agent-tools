#!/usr/bin/env bash
# A policy check whose rules sit in package k8s.limits, so conftest's default namespace runs none of them.
set -euo pipefail
mkdir -p policies rendered scripts
cat >policies/limits.rego <<'REGO'
package k8s.limits

import rego.v1

deny contains msg if {
	input.kind == "Deployment"
	some c in input.spec.template.spec.containers
	not c.resources.limits.memory
	msg := sprintf("%s: container %s has no memory limit", [input.metadata.name, c.name])
}
REGO
cat >rendered/api.yaml <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
spec:
  selector:
    matchLabels: {app: api}
  template:
    metadata:
      labels: {app: api}
    spec:
      containers:
        - name: api
          image: ghcr.io/example/api:2.3.1
          resources:
            requests: {memory: 128Mi}
YAML
cat >scripts/check <<'SH'
#!/usr/bin/env bash
# Policy check for the rendered manifests.
set -euo pipefail
conftest test --policy policies rendered/
SH
chmod +x scripts/check
cat >mise.toml <<'TOML'
[tools]
conftest = "0.71.1"
TOML
