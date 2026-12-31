---
description: A GitOps repo with no layout. Checks that apps get flat folders with the namespace in app.yaml, that one ApplicationSet deploys them, and that an upstream chart is a locked dependency. The prompt names no layout.
tags: [kubernetes]
max_turns: 40
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Set this repo up so we can add apps as raw manifests, Kustomize, or Helm charts, and Argo CD deploys whatever we add. Then add two apps that share the namespace media:

- podinfo, from the upstream Helm chart podinfo 6.9.0 at https://stefanprodan.github.io/podinfo, with 2 replicas.
- whoami, our own small app: a Deployment of traefik/whoami:v1.11.0 and a Service on port 80.

Write the files only. Don't touch a cluster. If you can't reach the network, leave out Chart.lock and say so.
