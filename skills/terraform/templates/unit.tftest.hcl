# Plan-only tests with a mocked provider. Copy to modules/<name>/tests/unit.tftest.hcl,
# then replace the example resources with the module's own.

mock_provider "aws" {
  # Fixed identity values, so ARNs and policies built from them are predictable.
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
    }
  }

  # Mocks return random strings, and a policy attribute must be valid JSON.
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name = "example"
}

run "creates_topic_with_defaults_unit_plan" {
  command = plan

  providers = {
    aws = aws
  }

  plan_options {
    refresh = false
  }

  assert {
    condition     = aws_sns_topic.this.name == "example"
    error_message = "Topic name should come from var.name."
  }
}

# Assert on count, not `!= null`: a missing instance errors instead of failing the assert.
run "policy_off_by_default_unit_plan" {
  command = plan

  providers = {
    aws = aws
  }

  plan_options {
    refresh = false
  }

  assert {
    condition     = length(aws_sns_topic_policy.this) == 0
    error_message = "No topic policy should be created unless publisher ARNs are given."
  }
}

run "policy_on_with_publishers_unit_plan" {
  command = plan

  providers = {
    aws = aws
  }

  plan_options {
    refresh = false
  }

  variables {
    publisher_arns = ["arn:aws:iam::222222222222:root"]
  }

  assert {
    condition     = length(aws_sns_topic_policy.this) == 1
    error_message = "A topic policy should be created when publisher ARNs are given."
  }

  # Filter nested blocks by a field, so the assert doesn't depend on block order.
  assert {
    condition = contains(flatten([
      for s in data.aws_iam_policy_document.this[0].statement : s.actions if s.sid == "AllowPublish"
    ]), "sns:Publish")
    error_message = "The policy should allow sns:Publish."
  }
}

# Feed a data source a realistic fixture, then assert on what the module derives from it.
run "uses_caller_account_in_output_unit_plan" {
  command = plan

  providers = {
    aws = aws
  }

  plan_options {
    refresh = false
  }

  override_data {
    target = data.aws_caller_identity.current
    values = {
      account_id = "333333333333"
    }
  }

  assert {
    condition     = output.owner_account_id == "333333333333"
    error_message = "owner_account_id should come from the caller identity."
  }
}

# One validation rule per negative run, so a failure names the rule that broke.
run "rejects_uppercase_name_unit_plan" {
  command = plan

  providers = {
    aws = aws
  }

  plan_options {
    refresh = false
  }

  variables {
    name = "Example"
  }

  expect_failures = [var.name]
}

run "rejects_malformed_publisher_arn_unit_plan" {
  command = plan

  providers = {
    aws = aws
  }

  plan_options {
    refresh = false
  }

  variables {
    publisher_arns = ["222222222222"]
  }

  expect_failures = [var.publisher_arns]
}
