# Terragrunt

Terragrunt runs Terraform or OpenTofu for a tree of units. Each unit is a directory with a `terragrunt.hcl` that points at a module and sets its inputs. The rules in the main skill still apply to the modules. This file covers the wiring.

## Read the layout first

- Find the root config. Current repos use `root.hcl`, included with `find_in_parent_folders("root.hcl")`. Older ones use a root `terragrunt.hcl` and a bare `find_in_parent_folders()`. Match the repo, and don't rename the root unless asked.
- Find the shared layers: `_envcommon/` or `common/` folders of partial configs included as a second `include`, and the per account values files that units read. These are `vars.yaml` and `common.yaml` read with `yamldecode(file(find_in_parent_folders("vars.yaml")))`, or `account.hcl` and `env.hcl` read with `read_terragrunt_config`.
- Learn the directory layout, such as `<account>/<env>/<region|global>/<service>/<thing>`, and put a new unit where its account, environment, and Region say it goes. Directory names are kebab case.
- A `terragrunt.stack.hcl` means the repo generates units from stacks. Edit the stack file, not the generated units.
- Check the Terragrunt version the repo pins, in `mise.toml`, `.terragrunt-version`, or CI. The CLI changed in 0.73 and later, and newer versions refuse some older commands.

## Use a released module

A unit only points at a released module. Don't write `.tf` files, `generate` blocks that write resources, or `source = "./"` in the live repo, because code there has no version, no tests, and no release.

- Find the module first: search the repo's module repos, and copy a similar unit. Use the newest release, and read its inputs for that version.
- When no module fits, stop and tell the user. They decide whether to write a new module, extend one, or change the approach.

## Write a unit

Write the blocks in this order: `terraform`, `include`, `locals`, `dependency`, then `inputs`. A reader then finds the module and its version on the first line.

```hcl
terraform {
  source = "git::git@github.com:acme/terraform-aws-storage.git//modules/bucket?ref=v2.3.0"
}

include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  name = "billing-exports"

  tags = merge(local.vars.tags, {
    Name           = local.name
    provision_path = "${local.vars.repo_path}/${path_relative_to_include()}"
  })

  vars = yamldecode(file(find_in_parent_folders("vars.yaml")))
}

dependency "kms" {
  config_path = "../kms"

  mock_outputs                            = yamldecode(file(find_in_parent_folders("mock_outputs.yaml")))
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  aws_region  = "us-west-2"
  kms_key_arn = dependency.kms.outputs.key_arn
  name        = local.name
  tags        = local.tags
}
```

- Pin `source` to an exact release tag with `?ref=vX.Y.Z`, or `?version=X.Y.Z` for a `tfr://` registry source. Never `?ref=main`, because a branch moves under you.
- Write `source` the way the repo's other units do. When unsure, use SSH (`git::git@github.com:<org>/<repo>.git//...`). Fall back to HTTPS (`git::https://github.com/<org>/<repo>.git//...`) only when SSH isn't available, such as in a CI runner with no SSH key.
- Wire units together with `dependency` blocks, not `terraform_remote_state` or hardcoded IDs, so Terragrunt orders the runs. Leave out `dependency` when there's none.
- Give each `dependency` `mock_outputs` limited to `init`, `validate`, and `plan`, so a unit plans before its dependency exists and never applies with a mock value. Load the repo's shared mock file when it has one.
- Build the unit's tags in `locals`, from the shared tags plus the unit's own, and pass them as `tags`. Compute paths with `path_relative_to_include()` instead of typing them.
- Pass `aws_region` to match the unit's Region directory. Don't rely on the module's default, which is wrong for every unit outside `us-west-2`.
- Put values shared by many units in the root or a shared values file once. Don't copy them into each unit.
- The root generates the backend with `remote_state`. On AWS the module configures its own provider, so the root generates no `provider` block. Don't write backend blocks in the module or the unit.
- Don't commit `.terraform.lock.hcl`. Terragrunt copies it between the unit and `.terragrunt-cache`.

## Secrets

Prefer a secret the module reads itself, through a data source, an `ephemeral` resource, or a write-only argument. A secret fetched in the unit, such as with `run_cmd`, becomes an input, and inputs land in state.

## Commands

| Task                               | Command                                    |
| ---------------------------------- | ------------------------------------------ |
| Plan one unit                      | `terragrunt plan`, in the unit's directory |
| Plan every unit below a directory  | `terragrunt run --all plan`                |
| Format HCL                         | `terragrunt hcl fmt`                       |
| Validate inputs against the module | `terragrunt hcl validate --inputs`         |
| Show the dependency order          | `terragrunt dag graph`                     |

- `run --all` replaces the deprecated `run-all`. Use the form the repo's pinned version supports.
- Plan with `run --all` only below the directory you changed, not the whole tree.
- The plan-only rule covers Terragrunt: never run `apply`, `destroy`, or `run --all apply`.
