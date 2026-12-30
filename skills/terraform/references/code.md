# Code

House rules for HCL, for repos that don't have their own. Match the repo's existing style first.

## Naming

- Use `snake_case` for resources, variables, outputs, and locals.
- Name a resource `this` when the module creates only one of that type. Otherwise name it for its role: `private`, `public`, `application_logs`.
- Don't repeat the type in the name: `aws_s3_bucket.logs`, not `aws_s3_bucket.logs_bucket`.
- Give a variable enough context to read alone: `vpc_cidr_block`, not `cidr`.
- Name booleans as a state or an action: `enable_nat_gateway`, `create_bucket`.

## Files

| File           | Holds                                                      |
| -------------- | ---------------------------------------------------------- |
| `versions.tf`  | `provider` blocks, then the `terraform` block              |
| `main.tf`      | Locals at the top, then data sources and resources         |
| `variables.tf` | Inputs                                                     |
| `outputs.tf`   | Outputs                                                    |
| `moved.tf`     | `moved`, `import`, and `removed` blocks during a migration |

- Keep locals and data sources in `main.tf`. Don't create `locals.tf`, `data.tf`, or `providers.tf`.
- Keep resources in `main.tf` until it reaches about 800 to 1000 lines. Below that size, add new resources to `main.tf`, even when they belong to a new concern.
- At that size, split resources by concern, such as `iam.tf` or `dns.tf`. Moving a resource to another file in the same module keeps its address, so the split needs no `moved` blocks and the plan shows no changes.

## Block order

Resource arguments, in this order:

1. `count` or `for_each`, then a blank line
2. Required arguments
3. Optional arguments and nested blocks
4. `tags`, only on a resource that `default_tags` doesn't reach. See [Tags and region](#tags-and-region).
5. `depends_on`, only for a dependency Terraform can't see
6. `lifecycle`

```hcl
resource "aws_nat_gateway" "this" {
  count = var.enable_nat_gateway ? 1 : 0

  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public["us-east-1a"].id

  depends_on = [aws_internet_gateway.this]

  lifecycle {
    create_before_destroy = true
  }
}
```

Every block that takes `count` or `for_each` puts it first, followed by a blank line: `resource`, `data`, `module`, and `dynamic`. The blank line separates how many from what, so a reviewer sees the repeat before the body:

```hcl
dynamic "string_equals" {
  for_each = each.value.target_tags

  content {
    key   = "aws:ResourceTag/${string_equals.key}"
    value = string_equals.value
  }
}
```

## Values that span lines

An argument whose value spans lines, such as a list, map, object, or function call, gets a blank line before and after it. `terraform fmt` aligns the `=` of neighboring arguments that fit on one line, and a value that spans lines in the middle of that run is easy to miss. A comment that belongs to the argument stays directly above it. The first argument in a block doesn't need a blank line above it.

Hard to scan, with `viewers` inside the aligned run:

```hcl
locals {
  engineers = "group:engineers@example.com"
  operators = "group:operators@example.com"
  viewers = [
    "group:architecture@example.com",
  ]
  auditors = "group:compliance@example.com"
}
```

Readable, with `viewers` set apart:

```hcl
locals {
  engineers = "group:engineers@example.com"
  operators = "group:operators@example.com"

  viewers = [
    "group:architecture@example.com",
  ]

  auditors = "group:compliance@example.com"
}
```

## Unfold nested values

Put each level of a nested value on its own line, so the indentation shows the structure. Unfold a value when it holds a collection inside another collection, or a list of two or more long strings, such as URLs or ARNs. When a list holds a single object, keep `[{` and `}]` together and unfold the levels inside. A flat, short value, such as `depends_on = [aws_iam_role.this]` or `tags = { team = "data" }`, stays on one line.

This applies to the code you write or change, even when nearby entries pack their values onto one line. Offer to unfold the rest separately, so the diff stays about one change.

Hard to read, with four levels on one line:

```hcl
"iam.workloadIdentityPoolProviders" = {
  rules = [{ allow = { values = ["https://sts.amazonaws.com", "https://token.actions.githubusercontent.com"] } }]
}
```

Readable, one level per line:

```hcl
"iam.workloadIdentityPoolProviders" = {
  rules = [{
    allow = {
      values = [
        "https://sts.amazonaws.com",
        "https://token.actions.githubusercontent.com",
      ]
    }
  }]
}
```

## Tags and region

On AWS, a module configures its own `aws` provider in `versions.tf`. The provider takes the Region and the tags from the module's inputs, so the module is self contained and the caller only passes values. Credentials come from the environment at run time, so the block sets none:

```hcl
# We set the credentials via env var at runtime
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = var.tags
  }
}

terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
```

Every AWS module takes the same two inputs:

```hcl
variable "aws_region" {
  description = "AWS Region the module's resources are in"
  type        = string
  default     = "us-west-2"
}

variable "tags" {
  description = "Tags for every resource, applied through the provider's default_tags"
  type        = map(string)
  default     = {}
}
```

- The caller, such as a Terragrunt unit, builds the tags and passes them as `tags`. `agent-tools:labels` says which keys and values to use.
- Don't set `tags` on an `aws_*` resource. `default_tags` reaches every one that supports tags, and a second copy on the resource is one more place to keep in sync.
- Set `tags = var.tags` only on a resource that `default_tags` doesn't reach. Read the variable directly, not a data source or a reshaping `for` loop.
- `aws_autoscaling_group` ignores `default_tags`. Pass `var.tags` in a `dynamic "tag"` block with `propagate_at_launch = true`.
- `awscc_*` resources get no provider level tags, because the `awscc` provider has no `default_tags`. Pass `var.tags` as is when the schema takes a map. When it takes a list of `{ key, value }` objects, convert it in one expression:

```hcl
resource "awscc_s3_bucket" "this" {
  bucket_name = var.name
  tags        = [for k, v in var.tags : { key = k, value = v }]
}
```

- Use `var.aws_region` wherever the module needs the Region, such as in an ARN or a name. Don't look it up with `data "aws_region"`. Don't set the `region` argument on resources.
- A module with its own provider block can't be called with `count`, `for_each`, or `depends_on`. Toggle resources inside the module instead.

Other providers handle default tags differently. Use the provider level setting when the provider has one, such as `default_labels` on `google`. Otherwise follow the repo.

## `awscc` for gaps in `aws`

Use the `aws` provider by default. Its resources get `default_tags`, and their arguments stay stable within a major version. `awscc` resources are generated from the CloudFormation schema, get no default tags, and can change shape between releases.

- Use `awscc` only when `aws` has no resource for the thing at the repo's pinned major, or lacks an argument the change needs. Check the `aws` docs for the pinned version first.
- When a newer `aws` major has it, ask the user to raise the pin instead of reaching for `awscc`.
- Say why on the resource in one comment, with a link to the missing resource or the provider issue.
- Add `awscc` to `required_providers`, and give it its own block in `versions.tf` with the module's Region:

```hcl
# We set the credentials via env var at runtime
provider "awscc" {
  region = var.aws_region
}

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    awscc = {
      source  = "hashicorp/awscc"
      version = "~> 1.0"
    }
  }
}
```

- Tag `awscc` resources from `var.tags`, as in [Tags and region](#tags-and-region). Mock both providers in plan tests, as in [testing.md](testing.md).
- When `aws` adds the resource later, move to it in its own change. Use a `removed` block with `destroy = false` for the `awscc` resource, and an `import` block for the `aws` one, so nothing is recreated. A `moved` block can't move a resource from `awscc` to `aws`.

Variable arguments: `description`, `type`, `default`, `sensitive`, `nullable`, then `validation`.

## Readable over clever

Write the plan a reviewer can predict. When a local takes more than a moment to read, rewrite it.

Hard to read:

```hcl
locals {
  rules = { for r in flatten([for sg, cfg in var.groups : [for p in cfg.ports : { key = "${sg}-${p}", sg = sg, port = p }]]) : r.key => r }
}
```

Readable, one step per local, each named for what it holds:

```hcl
locals {
  # One entry per security group and port pair, so each rule gets a stable key.
  group_ports = flatten([
    for group, config in var.groups : [
      for port in config.ports : { group = group, port = port }
    ]
  ])

  rules_by_key = { for rule in local.group_ports : "${rule.group}-${rule.port}" => rule }
}
```

Better still, when the input can change shape: take a flat list of rules as the variable, and drop the locals.

## Variables and outputs

- Use the narrowest type: `list(string)`, `map(string)`, or an `object()` with `optional()` attributes, not `any`.
- Group related settings into one object variable when they change together, such as a `logging` object, so callers can't set half of them.
- Give every optional attribute its default in the type, with `optional()`. Then `main.tf` reads the value directly:

```hcl
variable "logging" {
  description = "Access logging for the bucket"
  type = object({
    enabled        = optional(bool, true)
    retention_days = optional(number, 90)
    prefix         = optional(string, "logs/")
  })
  default  = {}
  nullable = false
}

resource "aws_cloudwatch_log_group" "access" {
  name              = "/s3/${var.name}"
  retention_in_days = var.logging.retention_days
}
```

Without `optional()`, the same default ends up in `main.tf` as `lookup(var.logging, "retention_days", 90)` or `try(var.logging.retention_days, 90)`, repeated at every use.

- Set `nullable = false` on a variable whose default you rely on.
- Validate what would otherwise fail at apply time, such as a CIDR, a name length, or an allowed value. Cross-variable validation needs 1.9 or later.
- An output returns what a caller needs, such as IDs, ARNs, and names. Return an object or a map for a group of related values. Never return a whole resource.

## Toggles and repeats

| Case                                    | OpenTofu 1.11 and later                | Terraform                      |
| --------------------------------------- | -------------------------------------- | ------------------------------ |
| Create one resource or module, or not   | `lifecycle { enabled = var.create_x }` | `count = var.create_x ? 1 : 0` |
| A set of things that may grow or shrink | `for_each` over a set or map           | Same                           |
| A set of things referenced by name      | `for_each` over a map                  | Same                           |

`enabled` reads better than `count`: the resource keeps a plain address, `aws_nat_gateway.this`, with no `[0]`, and evaluates to `null` when it's off.

```hcl
resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public["us-east-1a"].id

  lifecycle {
    enabled = var.enable_nat_gateway
  }
}

output "nat_gateway_id" {
  description = "NAT gateway ID, or null when it's off"
  value       = var.enable_nat_gateway ? aws_nat_gateway.this.id : null
}
```

- `enabled` can't be combined with `count` or `for_each`, and its value must be known at plan time, not sensitive, and not null.
- Switching a resource from `count = x ? 1 : 0` to `enabled` needs no `moved` block: OpenTofu moves `[0]` to the plain address itself. A module still needs `moved { from = module.x[0]  to = module.x }`.
- Terraform has no `enabled` argument. Keep `count` there, and read the resource in outputs with `try()`, which returns `null` when the toggle is off:

```hcl
output "nat_gateway_id" {
  description = "NAT gateway ID, or null when it's off"
  value       = try(aws_nat_gateway.this[0].id, null)
}
```

Use `try()` only for this. Anywhere else it hides a missing value.

With `count` over a list, removing the second item renumbers every item after it, and Terraform destroys and recreates them. `for_each` keys stay put.

- Key `for_each` on values known at plan time, such as names or AZs, not resource IDs.
- Switching an existing resource from `count` to `for_each` needs a `moved` block per item. See [state.md](state.md).
- A splat (`[*]`) doesn't work on a `for_each` resource. Use `values(aws_subnet.private)[*].id`, or a `for` expression for a map.

## Versions

```hcl
terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}
```

| Pin                            | Rule                                                                                        |
| ------------------------------ | ------------------------------------------------------------------------------------------- |
| `required_version` in a module | A floor (`>= 1.9`), so callers aren't forced onto one version                               |
| `required_version` in a root   | The version CI runs, with `~>` or exact                                                     |
| Providers                      | `~> <major>.<minor>` or `~> <major>.0`                                                      |
| Registry modules               | `~> <major>.0` in a `module` block. A Terragrunt `tfr://` source takes an exact `?version=` |
| Git modules                    | `?ref=` a tag or a commit SHA, not a branch                                                 |

Don't commit `.terraform.lock.hcl`, and keep it in `.gitignore`. Terragrunt copies the lockfile between the unit and `.terragrunt-cache`, so a committed copy churns on every run. Without a lockfile, `init` picks the newest provider version inside the `~>` pin, so keep the pin tight.

Run `terraform init -upgrade` only to change a pin on purpose, and in its own change.

## Features by version

Check the repo's version floor before you use one of these.

| Feature                                    | Terraform |
| ------------------------------------------ | --------- |
| `moved` blocks                             | 1.1       |
| `optional()` with defaults                 | 1.3       |
| `import` blocks                            | 1.5       |
| `terraform test`                           | 1.6       |
| `removed` blocks, `mock_provider` in tests | 1.7       |
| Provider-defined functions                 | 1.8       |
| Cross-variable validation                  | 1.9       |
| `ephemeral` resources                      | 1.10      |
| Write-only (`_wo`) arguments               | 1.11      |

OpenTofu forked at 1.5 and numbers its releases on its own. It has `ephemeral` resources and write-only arguments from 1.11, and state and plan encryption (`encryption` block), which Terraform doesn't. Check OpenTofu's docs for the version of any other feature.
