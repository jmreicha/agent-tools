---
description: A Kubernetes-only app from a text description. Checks Network and Security pages with Kubernetes content.
tags: [diagram]
max_turns: 80
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Write, Edit, Bash, Skill]
---

Make a draw.io diagram of our checkout app and save it as checkout.drawio in this folder.

It runs in namespace shop. An ingress-nginx Ingress for shop.example.com routes to Service checkout (port 80 to 8080), which fronts Deployment checkout (3 pods). checkout calls Service redis (6379), backed by StatefulSet redis. A NetworkPolicy lets only checkout pods reach redis on 6379. checkout runs as ServiceAccount checkout, bound by a Role to get Secret checkout-db.
