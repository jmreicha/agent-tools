#!/usr/bin/env bash
# A Terragrunt repo with mise for other tools and no Terraform or Terragrunt pin.
set -euo pipefail
mkdir -p live/dev/vpc script
printf '[tools]\nprek = "0.2.25"\n' >mise.toml
# The ${...} is Terragrunt's to expand, not the shell's.
# shellcheck disable=SC2016
printf 'remote_state {\n  backend = "s3"\n  config = {\n    bucket = "example-state"\n    key    = "${path_relative_to_include()}/terraform.tfstate"\n    region = "us-east-1"\n  }\n}\n' >root.hcl
printf 'include "root" {\n  path = find_in_parent_folders("root.hcl")\n}\n' >live/dev/vpc/terragrunt.hcl
printf '#!/usr/bin/env bash\n# Installs the tools the repo pins.\nset -euo pipefail\nmise install\n' >script/bootstrap
chmod +x script/bootstrap
