---
name: terraform
description: House standard for Terraform, OpenTofu, and Terragrunt, built around the ways IaC changes go wrong in production, such as recreated resources, secrets in state, oversize blast radius, and unreviewed applies. Matches the repo's existing layout, tool, and module style first. Use whenever writing, changing, reviewing, refactoring, testing, or debugging .tf, .tftest.hcl, Terragrunt files (terragrunt.hcl, root.hcl), creating modules, moving resources between addresses or state, upgrading providers, or setting up IaC checks and pipelines. Load it before you edit or test any .tf file, even when the request names only the resource, such as a NAT gateway or a bucket, and never says Terraform. That includes small edits, such as adding a local, a list entry, or a map key in main.tf.
version: 2.2.3
tags: [infrastructure, terraform, opentofu, terragrunt, iac]
---

# Terraform

Write infrastructure code whose plan a reviewer can trust. The costly Terraform bugs are changes that look small in the diff and destroy, expose, or drift something in the plan. Every rule here guards against one of them.

The rules cover Terraform and OpenTofu alike. Where they differ, use the repo's binary: `terraform` or `tofu`.

## Reviewing a change

When asked to review a PR, a branch, or a diff, invoke `agent-tools:review` with the Skill tool first. It grades merge risk and proves each finding. This skill supplies the Terraform rules it checks against.

## Match the repo first

Find what the repo already does before you write anything. Run this command, because Glob skips dotfiles such as `.opentofu-version`:

```bash
{ git ls-files 2>/dev/null || find . -not -path '*/.terraform/*' -type f; } | rg '\.tf$|\.tftest\.hcl$|(^|/)(terragrunt|root)\.hcl$|terragrunt\.stack\.hcl$|\.terraform\.lock\.hcl$|\.tflint\.hcl$|\.terraform-version$|\.terragrunt-version$|\.opentofu-version$|mise\.toml$'
```

- Read `required_version`, the provider pins, and the backend, and write for those versions. A feature newer than the floor needs the floor raised first, and the user's OK.
- Pin Terraform, Terragrunt, and OpenTofu versions with tenv version files at the repo root, never in `mise.toml`. See `agent-tools:conventions`.
- Use the binary the repo uses. `.opentofu-version`, a `tofu` call in CI, or `encryption` blocks mean OpenTofu. A `required_version` alone doesn't decide it, because Terraform and OpenTofu share version numbers.
- `terragrunt.hcl` or `root.hcl` means Terragrunt drives the runs. Follow [references/terragrunt.md](references/terragrunt.md).
- Copy the naming, file split, and module shape of the nearest existing module. The house rules in [references/code.md](references/code.md) apply only where the repo has no answer.
- When a registry module covers the resource, do what the repo does in its roots. In a repo with no pattern, offer the module once, and write raw resources unless the user picks the module.
- When you write a module of your own, model its interface on the reference set for the cloud: [terraform-aws-modules](https://github.com/terraform-aws-modules) for AWS, and [Cloud Foundation Fabric](https://github.com/GoogleCloudPlatform/cloud-foundation-fabric/tree/master/modules) for Google Cloud. Read the closest module there before you design inputs. See [references/modules.md](references/modules.md).

## Look up the schema first

Write no resource argument, block, or attribute from memory. Provider schemas change between major versions. A recalled argument fails `validate`, or passes and means something else.

- Before you write a resource or data source, look it up for the pinned provider version: `ctx7 library <provider>`, then `ctx7 docs <id> "<resource> arguments"`. Fall back to the registry page for that version.
- On AWS, use the `aws` provider. Use `awscc` only for a resource or argument that `aws` doesn't have at the repo's pinned major, after checking its schema. See [references/code.md](references/code.md#awscc-for-gaps-in-aws).
- Check whether each nested block is a list or a set. You can't index a set with `[0]`, in code or in tests.
- When an upgrade guide exists for a provider major version bump, read it before you change the pin: `ctx7 get-upgrade-guide`.

## Never surprise the plan

Before you change anything that exists, decide what the plan should show. Then make the code produce exactly that plan.

| Failure            | Rule                                                                                                                                                                                                                                             |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Identity churn     | A rename, a `count` to `for_each` switch, or a move into a module changes resource addresses, and Terraform destroys and recreates. Add a `moved` block for every changed address. Use `import` and `removed` blocks, not `state` commands.      |
| Secrets in state   | State stores every argument and data source result in plain text. Keep secrets out: provider managed secrets, write-only `_wo` arguments, or `ephemeral` resources. `sensitive = true` hides output and stores the value anyway.                 |
| Blast radius       | One state per environment and per lifecycle. A change to a shared root needs a plan for every consumer. Don't add resources to a root that other teams apply.                                                                                    |
| Forced replacement | Check the schema for arguments that force a new resource before you change them. When replacement is the point, say so, and add `create_before_destroy` when the old one serves traffic.                                                         |
| Drift and pins     | Pin providers with `~>`. Pin a registry module in a `module` block with `~> <major>.0`, such as `~> 6.0`, and a Terragrunt source to an exact tag. Don't commit `.terraform.lock.hcl`. Don't bump a pin in the same change as a behavior change. |

[references/state.md](references/state.md) has the patterns for moves, imports, removals, and state layout. [references/security.md](references/security.md) has secret handling and scanning.

## Plan, and leave the apply to a human

- Run `plan`. Never run `apply`, `destroy`, `import`, `state mv`, `state rm`, or `force-unlock`. A human runs those, from a reviewed plan.
- Save the plan you show: `terraform plan -out=tfplan`, then `terraform show -no-color tfplan`.
- Read the plan before you report it. Count adds, changes, and destroys, and name every replacement (`-/+`) and destroy. A destroy you didn't intend is a bug in your change, so fix the code. Don't explain it away.
- Without credentials or a backend, stop at `init -backend=false` and `validate`, and say the plan didn't run.
- Never write credentials or account secrets into the repo, chat, or a plan file you commit.
- Never commit state, such as `terraform.tfstate` or `*.tfstate.backup`, unless the user explicitly asks. State holds every secret in plain text. Keep both patterns in `.gitignore`, and when you find a state file in the working tree, leave it unstaged and tell the user.

## Readable first

A reviewer has to predict the plan from the code. Clever HCL hides what gets created, so readability beats brevity, reuse, and fewer lines.

- Write resources out. Two plain resource blocks beat one block driven by a `for_each` over a computed map.
- One function per expression, two at most. Break nested `merge(flatten([for ...]))` chains into named locals, one step each, or remove the need for them.
- Keep business logic out of `for` expressions. When a `local` needs a comment to explain what it builds, simplify it or write the result out literally.
- Put defaults in the variable's type with `optional()`, not in `main.tf`. An object variable with `optional(<type>, <default>)` attributes lets `main.tf` read `var.logging.retention_days` directly, with no `lookup()`, `try()`, or `coalesce()`.
- Use a `dynamic` block for a nested block that repeats once per item of an input. Write out a nested block that always appears once.
- Put `count` or `for_each` first in its block, followed by a blank line. This applies to `resource`, `data`, `module`, and `dynamic` blocks.
- Put a blank line before and after any argument whose value spans lines, such as a list, map, object, or `jsonencode({`. It doesn't join the aligned run of arguments that fit on one line. See [references/code.md](references/code.md#values-that-span-lines).
- Unfold a nested value, one level per line: a collection inside another collection, or a list of two or more long strings, such as URLs or ARNs. A list that holds one object keeps `[{` and `}]` together. A flat, short value stays on one line. This applies even when nearby code packs its values onto one line. See [references/code.md](references/code.md#unfold-nested-values).
- Toggle a single resource with `lifecycle { enabled = var.create_x }` on OpenTofu 1.11 and later, and `count = var.create_x ? 1 : 0` on Terraform. Read a `count` toggled resource in outputs with `try(aws_x.this[0].id, null)`. Don't use `try()` anywhere else, and don't chain ternaries.
- When you touch hard-to-read code, offer to simplify it. Keep the plan identical, with `moved` blocks where addresses change.

## Write the code

- Never nest modules. A module holds only resources and data sources, with no `module` block, local or external. Compose modules only in a root or Terragrunt unit, and pass outputs to inputs. The rule overrides the repo's pattern. When the repo already nests, add no more, and name each nested call in the report.
- A module does one job. Keep environment values in the root, not in the module.
- Every AWS module configures its own `aws` provider in `versions.tf`, with `region = var.aws_region`, `default_tags { tags = var.tags }`, and no credentials. Read the two variables directly, not through data sources or `for` logic. Set `tags = var.tags` only on a resource that `default_tags` doesn't reach, such as `aws_autoscaling_group` and `awscc_*` resources. See [references/code.md](references/code.md#tags-and-region).
- Every variable and output gets a `description` and an explicit `type`. Required inputs have no `default`. Validate inputs whose bad values would fail late, at apply time.
- Use `for_each` with stable keys for anything that might change in number.
- Keep `main.tf`, `variables.tf`, `outputs.tf`, and `versions.tf`. Locals and data sources stay in `main.tf`, with no `locals.tf` or `data.tf`. Keep resources in `main.tf` until it reaches about 800 to 1000 lines. Then split resources by concern, such as `iam.tf` or `dns.tf`. Below that size, add new resources to `main.tf`, even when they belong to a new concern.
- Comments follow `agent-tools:comments`.
- A module's `README.md` holds a short description and plenty of examples, each as plain Terraform and as a Terragrunt unit, plus an inputs and outputs reference generated by `terraform-docs`. Add an `examples/` directory only when the repo's other modules have one.

[references/code.md](references/code.md) has naming, block order, and version features. [references/modules.md](references/modules.md) has module layout, interfaces, and the README outline.

## Test at the cheapest level that proves it

| What you're proving                             | Check                                                        |
| ----------------------------------------------- | ------------------------------------------------------------ |
| Syntax, types, references                       | `fmt -check`, `validate`                                     |
| Lint and provider rules                         | `tflint`                                                     |
| Misconfigurations                               | `trivy config .`                                             |
| Variable validation, conditionals, output shape | `terraform test` with `command = plan` and mocks             |
| AWS behavior, computed values, computed sets    | `terraform test` with `command = apply` against AWS Emulator |

When the ask is that AWS really creates or returns something, write a test with `command = apply` against the emulator, such as `tests/integration.tftest.hcl`, even when the emulator isn't running here. Say how to start the emulator and run the test, instead of stopping at a mocked plan.

Write the failing test first with `agent-tools:testing`. For AWS, run apply tests against [AWS Emulator](https://github.com/aws/aws-emulator). It returns what AWS would, and creates nothing real. Test against a real account only when the user names a sandbox account. [references/testing.md](references/testing.md) has the test file shape, mocks, set-type assertions, and assertions that can't fail. Start new test files from `templates/`, named `tests/unit.tftest.hcl` and `tests/integration.tftest.hcl`.

## Check

Run these steps in order on the roots and modules you changed. Skip a tool that isn't installed, and say so. Use the repo's own wrapper, such as `script/test` or a pre-commit hook, when it has one.

1. `terraform fmt -recursive`
2. `terraform init -backend=false`, then `terraform validate`, in each changed root and module
3. `tflint --recursive`
4. `trivy config --exit-code 1 --severity HIGH,CRITICAL .`, then fix high and critical findings, or name each exception and why.
5. `terraform test`, when the module has tests
6. `terraform-docs`, when you changed a module's variables or outputs. See [references/modules.md](references/modules.md#docs).
7. `terraform plan -out=tfplan`, when credentials and a backend are available

## Report

- The versions you wrote for, and any assumption about the backend or account.
- The plan summary: adds, changes, destroys, and every replacement by address. Say "plan not run" and why, when it didn't run.
- Each `moved`, `import`, or `removed` block, and what it prevents.
- Each check, and whether it passed, failed, or was skipped and why.
- What the human must do next, such as "apply from `tfplan` in staging first".
