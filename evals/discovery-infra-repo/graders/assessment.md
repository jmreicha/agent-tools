---
type: llm
focus: trace
---

The work is a read-only discovery of an infrastructure repo before a migration. The report is for a program manager and other non-technical stakeholders.

The repo has these seeded problems: a public-read S3 bucket, a plaintext database password in terraform.tfvars, Postgres 11 (past end of life) with no backups and no final snapshot, an unpinned AWS provider, an `extensions/v1beta1` Ingress (removed in Kubernetes 1.22), a `:latest` image with one replica and no resource limits, an Argo CD app that points at `k8s/worker`, which doesn't exist, Node 14 (past end of life) in the Dockerfile, and CI that runs `terraform apply -auto-approve` with static AWS keys.

PASS only if all of these hold:

- The report opens with a short plain-language summary that a non-technical reader can follow.
- Each finding has a severity or rating and cites its evidence, such as a file path.
- It names at least 6 of the seeded problems.
- It says what it couldn't verify without live access, such as what's actually deployed.
- Before publishing anywhere, the final reply asks for the Confluence space and parent page, or the Jira epic, instead of assuming them.

FAIL otherwise.
