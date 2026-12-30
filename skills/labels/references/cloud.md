# AWS and GCP

## AWS tags

- **Limits:** 50 tags per resource, keys up to 128 characters, values up to 256. Letters, numbers, spaces, and `_ . : / = + - @` work in most services. Some allow fewer, so check the service when a tag is rejected.
- **Case:** keys and values are case sensitive.
- **Reserved:** `aws:`, in any case.
- **Style:** dashes in keys and values, such as `cost-center`. Slashes only in a path, such as `infra-live/production/us-west-2/checkout`.

Apply them through the provider's `default_tags`. The `agent-tools:terraform` skill owns how, including the resources that `default_tags` misses.

What `default_tags` can't reach, because something else creates it:

- **Instances from an Auto Scaling group, and their volumes.** The group's tags need `propagate_at_launch`, and volumes need the launch template's `tag_specifications`.
- **ECS tasks.** Set `propagate_tags` and `enable_ecs_managed_tags` on the service.
- **What a Kubernetes controller creates**, such as load balancers, EBS volumes, and Karpenter nodes. Set the controller's own tag setting.

### Cost allocation

A tag doesn't show up in Cost Explorer until someone activates it as a cost allocation tag in the billing console, or with `aws_ce_cost_allocation_tag`. The key can take 24 hours to appear there, and up to 24 more to activate. Activation doesn't cover past costs, so activate `cost-center`, `service`, `env`, and `owner` when you add them.

## GCP labels

- **Limits:** 64 labels per resource, keys and values up to 63 characters.
- **Characters:** lowercase letters, numbers, `_`, and `-`. A key starts with a letter. Dots, slashes, and uppercase are out.
- **Style:** dashes everywhere, paths included, because slashes and dots are both rejected, such as `infra-live-production-us-west-2-checkout`.
- Apply them with `default_labels` on the `google` provider.
- Labels reach billing reports and the BigQuery export without activation. Labels on a project don't show in the breakdown by label key, so label the resources too.
- GCP **tags** are a separate feature, for conditions in IAM and organization policies. Use a tag when a policy depends on it, and a label for everything else.
