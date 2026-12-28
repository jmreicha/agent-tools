# Read-only sources

Every command here reads. Run AWS calls through the read role, such as `aws-vault exec lytxread -- aws …`, and Kubernetes calls with an explicit `--context`.

## AWS

| What                      | Command                                                                                            |
| ------------------------- | -------------------------------------------------------------------------------------------------- |
| Everything indexed        | `aws resource-explorer-2 search --query-string '*'` (needs an aggregator index)                    |
| Everything AWS Config saw | `aws configservice list-discovered-resources --resource-type <type>`                               |
| Tagged resources          | `aws resourcegroupstaggingapi get-resources` (resources that never had a tag are missing)          |
| Who changed it by hand    | `aws cloudtrail lookup-events --lookup-attributes AttributeKey=ResourceName,AttributeValue=<name>` |
| Images                    | `aws ecr describe-repositories`, `aws ecr describe-images --repository-name <repo>`                |
| Databases                 | `aws rds describe-db-instances`: engine version, backups, multi AZ                                 |

A live resource that no Terraform state lists is click-ops. Compare ARNs or IDs against `terraform state list`, or `terragrunt run --all -- state list`.

Usage and age signals for whether an item is in use:

- `aws iam get-role --role-name <r>` returns `RoleLastUsed`. `aws iam generate-credential-report` covers users and keys.
- `aws cloudwatch get-metric-statistics` for invocations, connections, or requests over the last 30 or 90 days.
- `aws ecr describe-images` returns `lastRecordedPullTime`.
- Create dates live on the resource, such as `CreateTime` or `LastModified`, and in CloudTrail's create event. CloudTrail lookup only covers 90 days, so older events need the trail's S3 bucket or Athena.

## Wiz

Wiz holds a cross-account inventory and its security findings. Use it to find resources the tagging API misses and to pull existing findings, instead of rediscovering them. Cite the Wiz issue ID as evidence.

## GitHub

- `gh search code --owner <org> "<name or ARN>"` finds the repo that mentions a resource.
- `gh repo view <repo> --json isArchived,pushedAt` and `gh api repos/<repo>/commits?per_page=1` show whether the code is still alive.
- `git log --since <date> --until <date>` around a resource's create date finds the change that made it.

## Terraform and Terragrunt

- `terraform plan -lock=false -refresh-only` shows drift without taking the state lock.
- Read `required_providers` and `.terraform.lock.hcl` for pins, and module `source` refs for unpinned modules.
- Read every `*.tfvars` for literal secrets. Record the path, not the value.

## Kubernetes

- `kubectl --context <ctx> get deploy,sts,ds,cronjob -A -o wide` for workloads, images, and replicas.
- `kubectl --context <ctx> get ingress,svc -A` for what's exposed.
- `kubescape scan framework nsa --kube-context <ctx> --keep-local` for security posture, when it's installed and Wiz doesn't cover the cluster. Never install its operator.
- `kubectl --context <ctx> version` for the server version, checked against endoflife.date (`amazon-eks`).
- [pluto](https://github.com/FairwindsOps/pluto) (`aqua:FairwindsOps/pluto` in mise) finds deprecated and removed APIs: `pluto detect-files -d <dir>` for manifests, `pluto detect-helm` for releases.

## Argo CD

- `argocd app list -o wide` for sync and health per app, and `argocd app get <app>` for its source.
- Check each app's `path` exists at its `targetRevision`. Flag `automated.prune` on a moving revision such as `HEAD`.
- Live objects with no `argocd.argoproj.io/instance` label aren't managed by Argo CD.

## Docker

- Read each `FROM` for the base image and tag. Check its runtime against endoflife.date.
- Flag `:latest` or untagged images, root users (no `USER`), and secrets in `ARG` or `ENV`.

## CI

- Read `.github/workflows/` for what deploys and how: `apply -auto-approve`, static cloud keys instead of OIDC, and actions pinned to a tag instead of a SHA.

## End of life

`curl -s https://endoflife.date/api/v1/products/<product>/releases/<version>` returns `isEol` and `eolFrom`, for products such as `postgresql`, `nodejs`, `amazon-eks`, and `python`.
