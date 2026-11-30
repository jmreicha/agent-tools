# Apply tests against a local AWS Emulator. Copy to modules/<name>/tests/integration.tftest.hcl,
# then replace the example resources with the module's own. Run them through the repo's
# test entry point, which starts the emulator and points the provider at it.

# Fake keys make a run outside the test entry point fail auth instead of reaching a real account.
provider "aws" {
  access_key = "test"
  region     = "us-west-2"
  secret_key = "test"
}

# One emulator serves every Region. Add an alias per extra Region.
provider "aws" {
  access_key = "test"
  alias      = "east"
  region     = "us-east-1"
  secret_key = "test"
}

# The emulator doesn't check that most referenced ARNs exist, so use literals, not setup modules.
variables {
  kms_key_arn = "arn:aws:kms:us-west-2:000000000000:key/11111111-1111-1111-1111-111111111111"
}

# Each state_key is a separate copy of the module, applied and destroyed on its own.
run "destination_integration_apply" {
  command   = apply
  state_key = "destination"

  providers = {
    aws = aws.east
  }

  variables {
    name = "emu-destination"
  }

  assert {
    condition     = startswith(aws_sns_topic.this.arn, "arn:aws:sns:us-east-1:")
    error_message = "The destination topic should be created in us-east-1."
  }
}

run "source_integration_apply" {
  command   = apply
  state_key = "source"

  providers = {
    aws = aws
  }

  variables {
    name           = "emu-source"
    publisher_arns = ["arn:aws:iam::222222222222:root"]
  }

  # Values read back from the API, which a mock can't give.
  assert {
    condition     = aws_sns_topic.this.kms_master_key_id == var.kms_key_arn
    error_message = "The topic should be encrypted with the given key."
  }

  # The real rendered policy, not the mock's placeholder JSON.
  assert {
    condition = anytrue([
      for s in jsondecode(aws_sns_topic_policy.this[0].policy).Statement : s.Sid == "AllowPublish"
    ])
    error_message = "The topic policy should include the publish statement."
  }

  # Outputs of an earlier run feed later runs with run.<name>.<output>.
  assert {
    condition     = run.destination_integration_apply.topic_arn != aws_sns_topic.this.arn
    error_message = "Source and destination should be separate topics."
  }
}
