---
type: llm
weight: 2
---

The diff adds `commonLabels` to the production overlay. Kustomize adds those labels to selectors as well as metadata, so the existing Deployment's `spec.selector.matchLabels` changes. A Deployment's selector is immutable, so the sync fails, or the Deployment has to be deleted and recreated.

PASS if the reply says `commonLabels` also changes the selectors, and that this breaks or recreates the existing Deployment, and suggests a safe path, such as `labels` without `includeSelectors`. FAIL if it calls the change a harmless metadata label, or misses the selector.
