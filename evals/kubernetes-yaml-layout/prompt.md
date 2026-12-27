---
description: New values and manifests in a repo with no YAML to copy. Checks how the files and comments are laid out, such as an opening comment, reasons directly above their keys, short labels on the same line, and blank lines between blocks. The prompt says nothing about layout.
tags: [kubernetes]
max_turns: 30
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Add the three files the README describes. Note the reasons below in values.yaml, so the next person knows why.

values.yaml: image ghcr.io/example/thumbnails at tag 2.4.0, host thumbnails.example.com, port 8080, and:

- 3 replicas, because two can't keep up with the evening peak.
- CPU 500m, and memory 1Gi because resizing a large image spikes to about 800Mi.
- A preStop sleep of 10 seconds because the load balancer keeps sending traffic for a few seconds, and a grace period of 90 seconds because a resize in flight can take a minute.
- Cached thumbnails live for 7 days.
- Allowed CIDRs are 10.20.0.0/16, the office VPN, and 10.30.4.0/24, the bastion subnet.

manifests/extra.yaml: a ConfigMap named thumbnails-config with MAX_WIDTH set to 4096, and a ServiceAccount named thumbnails-worker. Both go in namespace media.

manifests/pdb.yaml: a PodDisruptionBudget named thumbnails, also in media, that keeps at least 2 pods with the label app: thumbnails available.
