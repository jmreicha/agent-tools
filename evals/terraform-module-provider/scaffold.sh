#!/usr/bin/env bash
# An empty module repo, so the module's provider and tag handling come from the skill alone.
set -euo pipefail
mkdir -p modules
cat >README.md <<'MD'
# terraform-aws-messaging

Terraform modules for AWS messaging services. Each module lives in `modules/<name>/`.
MD
cat >.gitignore <<'TXT'
.terraform/
.terraform.lock.hcl
*.tfstate
*.tfstate.backup
TXT
