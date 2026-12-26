# Apps on a shared chart

An app repo holds values, and a shared chart in another repo renders them. The app's checks must render what the deployer renders: the same values, merged the same way, at the chart version that environment runs.

## Validate each environment

Loop over the environments, and for each one:

1. Merge the base values with that environment's overlay only. Merging every overlay at once hides a value that's missing from one of them.
2. Run the shared policies on the merged file, as in [testing.md](testing.md#policy).
3. Render with the chart version that environment is pinned to, read from the same file the deployer reads. A check against the chart's main branch passes on values that production's older chart rejects.
4. Pass placeholders for the values the deployer injects, such as an account ID.
5. Check config the chart can't see into, such as an app config file inside a values string, with the app itself. Start the real binary on the extracted config with placeholder secrets. Pass when it gets past its config check, such as at the first refused database connection, then stop it. Bound the wait.

Run every environment even after one fails, and exit nonzero at the end. Offer an override for the chart and policy paths, so the check runs offline against a local checkout.

## Pin and hold back

- Pin the chart per cluster, not per app, so a chart release rolls out one cluster at a time.
- Let an app hold back one environment with an exact release tag and a reason beside it. Deny branches and floating tags there with policy.
- When a bot writes image tags into a values file, keep formatters off that file. If the Argo CD app has several sources, tell the bot which repo to write to.

## Workload traps

- **Shutdown:** `terminationGracePeriodSeconds` must be longer than the `preStop` sleep plus the time the app takes to drain. Set all three together.
- **Long requests:** set the route's request and backend timeouts when responses stream for minutes. A gateway's default can cut them off, and the app only logs an aborted request.
- **Values injected at pod creation:** a webhook injects some values, such as an IAM role ARN, only when the pod starts. Put a checksum of the source value in the pod template's annotations, so a change rolls the pods.
- **Sidecars:** containers in a pod share one network namespace, so give each sidecar its own health and metrics ports.
