#!/usr/bin/env bash
# A Crossplane v2 platform whose check runs render only, so schema errors in XRs pass.
set -euo pipefail
mkdir -p platform examples scripts
cat >platform/xrd.yaml <<'YAML'
apiVersion: apiextensions.crossplane.io/v2
kind: CompositeResourceDefinition
metadata:
  name: xqueues.platform.example.org
spec:
  group: platform.example.org
  names: {kind: XQueue, plural: xqueues}
  scope: Namespaced
  versions:
    - name: v1alpha1
      served: true
      referenceable: true
      schema:
        openAPIV3Schema:
          type: object
          properties:
            spec:
              type: object
              required: [name]
              properties:
                name: {type: string, maxLength: 70}
                visibilityTimeoutSeconds: {type: integer, minimum: 0, maximum: 43200}
YAML
cat >platform/composition.yaml <<'YAML'
apiVersion: apiextensions.crossplane.io/v1
kind: Composition
metadata:
  name: xqueues
spec:
  compositeTypeRef: {apiVersion: platform.example.org/v1alpha1, kind: XQueue}
  mode: Pipeline
  pipeline:
    - step: queue
      functionRef: {name: function-patch-and-transform}
      input:
        apiVersion: pt.fn.crossplane.io/v1beta1
        kind: Resources
        resources:
          - name: queue
            base:
              apiVersion: sqs.aws.m.upbound.io/v1beta1
              kind: Queue
              spec:
                forProvider: {region: us-west-2}
            patches:
              - type: FromCompositeFieldPath
                fromFieldPath: spec.visibilityTimeoutSeconds
                toFieldPath: spec.forProvider.visibilityTimeoutSeconds
YAML
cat >platform/functions.yaml <<'YAML'
apiVersion: pkg.crossplane.io/v1
kind: Function
metadata:
  name: function-patch-and-transform
spec:
  package: xpkg.crossplane.io/crossplane-contrib/function-patch-and-transform:v0.9.0
---
apiVersion: pkg.crossplane.io/v1
kind: Provider
metadata:
  name: provider-aws-sqs
spec:
  package: xpkg.crossplane.io/crossplane-contrib/provider-aws-sqs:v2.7.0
YAML
cat >examples/xr.yaml <<'YAML'
apiVersion: platform.example.org/v1alpha1
kind: XQueue
metadata:
  name: orders
  namespace: team-a
spec:
  name: orders
  visibilityTimeout: 60
YAML
cat >scripts/check <<'SH'
#!/usr/bin/env bash
# Renders every example XR, so a broken composition fails CI.
set -euo pipefail
for xr in examples/*.yaml; do
  crossplane composition render "$xr" platform/composition.yaml platform/functions.yaml >/dev/null
done
SH
chmod +x scripts/check
cat >README.md <<'MD'
# platform

Crossplane 2.3 on every cluster. Run `scripts/check` before you merge.
MD
