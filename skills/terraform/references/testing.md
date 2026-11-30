# Testing

Use `terraform test` (or `tofu test`) for module logic. Static checks catch syntax and misconfiguration, and tests prove behavior: validation rules, conditionals, and the shape of outputs.

## Test file

Plan tests with mocks live in `tests/unit.tftest.hcl`, and apply tests against the emulator in `tests/integration.tftest.hcl`. Keep those exact names, because test wrappers pick files by name, and a file named anything else may never run. Each `run` block plans or applies the module and asserts on the result:

```hcl
mock_provider "aws" {}

variables {
  name = "billing"
}

run "rejects_an_uppercase_name_unit_plan" {
  command = plan

  providers = {
    aws = aws
  }

  plan_options {
    refresh = false
  }

  variables {
    name = "Billing"
  }

  expect_failures = [var.name]
}

run "turns_on_versioning_by_default_unit_plan" {
  command = plan

  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning should be on unless the caller turns it off."
  }
}
```

- Name each `run` in snake case for the behavior it proves, and end the name with its kind: `_unit_plan` for a `command = plan` run with mocks, and `_integration_apply` for a `command = apply` run against the emulator. The test output then shows which kind failed, without opening the file.
- Test a validation rule with `expect_failures`, pointing at the variable. Break one rule per run, so a failure names the rule.
- Put shared inputs in a `variables` block at the top of the file, and override per run.
- Give every `run` block `providers = { aws = aws }` and `plan_options { refresh = false }`, as in the example. It's house style. Every run then names its provider and skips the refresh.
- Assert on what the module builds: resources, `local.*`, and `output.*`. An assertion on a `var.*` input only proves Terraform read the input.
- Start from the templates: `cp <this skill dir>/templates/unit.tftest.hcl tests/` for plan tests, and `templates/integration.tftest.hcl` for emulator tests. Replace the example SNS resources with the module's own.
- Write the test first and watch it fail, with `agent-tools:testing`.

## Pick the backend for the test

| Test                                                                                | Run against                                      | Cost                    |
| ----------------------------------------------------------------------------------- | ------------------------------------------------ | ----------------------- |
| Inputs, validation, conditionals, counts, known arguments                           | `command = plan` and `mock_provider`             | Free, no network        |
| AWS behavior: computed values, set-type blocks, API defaults, how resources connect | `command = apply` against AWS Emulator           | Free, local, no account |
| What the emulator doesn't cover, or IAM and security behavior                       | `command = apply` against a real sandbox account | Real resources          |

For AWS, the emulator is the default for any test that applies. It runs the real AWS APIs locally, so a test sees the IDs, ARNs, defaults, and errors AWS would return. A mock only returns values you made up.

`command = apply` is the default when a `run` block doesn't set one. Set the command on every block, so a test never applies by accident.

Run tests against a real account only when the user names a sandbox account. `terraform test` destroys what it created at the end, but a failed run can leave resources behind, so tell the user which account to check.

<!-- vale Google.Headings = NO -->

## AWS Emulator

<!-- vale Google.Headings = YES -->

[AWS Emulator](https://github.com/aws/aws-emulator) serves the AWS APIs on `https://127.0.0.1:9297`. Each run generates its own credentials and certificate under `~/.aws/emulator/9297/`.

1. Start it. On Linux, install the package and run `aws-emulator --telemetry off`. On macOS and Windows, build its Docker image and run it, publishing the port on `127.0.0.1` only. Its [getting started guide](https://docs.aws.amazon.com/emulator/latest/userguide/getting-started.html) has both paths. The `aws-emulator` agent skill can set it up: `aws agent-toolkit add-skill --skill-name aws-emulator --region us-east-1`.
2. Point the AWS provider at it, in the shell that runs the tests. The provider reads `AWS_ENDPOINT_URL` and `AWS_CA_BUNDLE`, so the test needs no provider changes:

```bash
export AWS_ENDPOINT_URL=https://127.0.0.1:9297
export AWS_SHARED_CREDENTIALS_FILE=~/.aws/emulator/9297/emulator_credentials
export AWS_CONFIG_FILE=~/.aws/emulator/9297/config
export AWS_CA_BUNDLE=~/.aws/emulator/9297/ca.pem
export AWS_EC2_METADATA_DISABLED=true
export AWS_REGION=us-east-1
unset AWS_PROFILE AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
terraform test
```

3. Unset every variable that supplies real credentials, as in the last line. Environment credentials win over the credentials file, so a leftover key signs requests for your real account, and the emulator rejects them.

### Run it in Docker

On macOS, add `emulator build|up|down|status|env` subcommands to `script/setup`, and create `script/setup` if the repo has none:

- **build:** upstream publishes no image, only an RPM at `latest`. Build from a Dockerfile on stdin, so no build context is needed. Use `docker build --pull` and `ADD https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/latest/aws-emulator-<aarch64|x86_64>.rpm`, picking the file by `TARGETARCH`. Run as a non-root user with `HOME` set, and use the entrypoint `aws-emulator -b 0.0.0.0 --auth off --telemetry off`.
- **up:** remove any old container first, because state lives only in memory. Run with `-p 127.0.0.1:9297:9297`. The CA is regenerated on every start, so poll until `docker cp <name>:$HOME/.aws/emulator/9297/ca.pem` and `curl --cacert <ca> https://127.0.0.1:9297/__admin/health` both succeed. On timeout, remove the container, so `status` doesn't report a half-started one.
- **status:** exit 0 when the container is running.
- **env:** print exports for the caller to `eval`. Unset `AWS_PROFILE`, `AWS_SESSION_TOKEN`, and `AWS_VAULT`, set `AWS_CONFIG_FILE` and `AWS_SHARED_CREDENTIALS_FILE` to `/dev/null`, and set `AWS_ACCESS_KEY_ID=test` and `AWS_SECRET_ACCESS_KEY=test`, which `--auth off` accepts. Then set `AWS_EC2_METADATA_DISABLED=true`, `AWS_ENDPOINT_URL`, and `AWS_CA_BUNDLE`. Quote paths with `printf %q`.

In `script/test`, start the emulator only when an integration file is selected. Reuse one that's already running, and stop only one you started:

```bash
if ! script/setup emulator status; then
  script/setup emulator up
  trap 'script/setup emulator down' EXIT
fi
eval "$(script/setup emulator env)"
```

- Wrap these steps in the repo's test entry point, such as `script/test`, so CI and people run them the same way.
- Set `access_key = "test"` and `secret_key = "test"` on the providers in integration files. A run outside the entry point then fails auth, and never reaches a real account.
- Use literal ARNs in a `variables` block at the top of the file for things the module only references, such as KMS keys and SNS topics. The emulator doesn't check that most of them exist, so a setup module adds nothing.
- Use `state_key` to apply the module more than once in a file, such as a source and a destination. Pass values between runs with `run.<name>.<output>`.
- Break the module once for each new assertion, and watch the test fail.
- One emulator serves every Region. Set the Region on each provider block, with an alias for each extra Region, and keep one endpoint.
- Probe each service the module uses: create its resources and call the operations the test needs. Rebuild the emulator from the latest release first, because a stale local image reports gaps that newer releases fixed. The [releases page](https://github.com/aws/aws-emulator/releases) fidelity scores are a starting point. A service it doesn't support yet goes to `mock_provider` or a sandbox account.
- Keep `127.0.0.1` in the endpoint, not `localhost`, so S3 requests put the bucket in the path. S3 Control requests don't reach the emulator.
- Its docs say it isn't for security testing. Don't use it to prove that a policy denies something.
- The emulated resources live only as long as the emulator process. Restart it for a clean run.

## Mocks

Use `mock_provider` for plan-only tests of module logic, where no AWS behavior is involved. It returns made-up values for computed attributes. Set the ones an assertion depends on:

```hcl
mock_provider "aws" {
  mock_resource "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::billing"
    }
  }
}
```

Use `mock_data` defaults for data sources that most runs read, such as `aws_caller_identity`. Give an attribute that must parse a valid value, such as JSON for `aws_iam_policy_document.json`.

Use `override_resource` or `override_data` inside a `run` block to fix a value for that run only. A data source fixture tests the logic that reads it, such as a lookup or filter:

```hcl
run "picks_the_newest_version_unit_plan" {
  command = plan

  override_data {
    target = data.aws_ssm_parameters_by_path.versions
    values = {
      names  = ["/app/v1", "/app/v3", "/app/v2"]
      values = ["1", "3", "2"]
    }
  }

  assert {
    condition     = local.latest_version == "3"
    error_message = "The newest version should win."
  }
}
```

Add a run where the fixture lacks the value the module looks for, to prove the missing case. When a test needs real AWS behavior, use the emulator instead of more overrides.

When the module uses more than one provider, such as `aws` and `awscc`, declare a `mock_provider` for each.

When a repo's Google Cloud plan tests use the real `google` provider with `access_token = "placeholder"`, keep that instead of `mock_provider`. A mock returns no plan time defaults for computed attributes.

## Set-type blocks

Many nested blocks are sets, and a set can't be indexed. `rule[0]` fails with "Cannot index a set value". Check the schema, then iterate:

```hcl
assert {
  condition = alltrue([
    for rule in aws_s3_bucket_server_side_encryption_configuration.this.rule :
    alltrue([for d in rule.apply_server_side_encryption_by_default : d.sse_algorithm == "aws:kms"])
  ])
  error_message = "Encryption should use KMS."
}
```

A set built only from inputs is known at plan, so `length()` and `for` checks work with mocks. A set whose members include a computed value, such as an ARN, is unknown at plan, so that check needs `command = apply`, against the emulator.

To find one block in a list or set without depending on order, filter on a field: `[for s in data.aws_iam_policy_document.this.statement : s.actions if s.sid == "AllowPublish"]`.

## Assertions that can't fail

Each of these passes no matter what the module does:

- `aws_x.this["key"] != null`. A missing key is an error, not `false`. Use `contains(keys(aws_x.this), "key")` or `length()`.
- `var.enabled ? <check> : true`. The run sets `var.enabled`, so only one branch ever runs. Write a run for each branch.
- An assertion on `var.*` alone, which only proves the input was read.
- A check on a value the mock made up. Set it with `mock_resource` or `override_*`, or move the test to the emulator.

## Beyond `terraform test`

- When the module has an `examples/` directory, run `init -backend=false` and `validate` in each example. README examples aren't run, so check their variable names against `variables.tf` by hand.
- Use Terratest only when the repo already does, or when a test must call the deployed system, such as an HTTP check against a load balancer.
