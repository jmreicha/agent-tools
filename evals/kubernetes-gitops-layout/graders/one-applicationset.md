---
type: llm
weight: 3
focus: { source: file, path: kubernetes/lab/system/apps.yaml }
---

This file sets up how Argo CD deploys the apps in the repo.

PASS if one ApplicationSet finds apps by their `app.yaml` files, takes each app's name from its folder and its namespace from `app.yaml`, and generates the Applications outside the `argocd` namespace, under an AppProject that denies platform namespaces such as `argocd`. FAIL if any of these is missing, or if the template under `source` names a tool, such as `helm` or `kustomize`.
