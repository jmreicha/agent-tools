# Apps on a shared chart

An app repo holds only values. A shared chart in another repo renders them. The app's checks must render what the deployer renders: the same values, merged the same way, with the chart version that environment runs. A check that renders anything else passes on values that production rejects.

## Validate each environment

Run these steps once per environment:

1. Merge the base values with that environment's overlay, and no other overlay. A merge of every overlay at once hides a value that one of them is missing.
2. Run the shared policies on the merged file, as in [the policy tier](testing.md#policy).
3. Render with the chart version that environment pins. Read the version from the file the deployer reads. A render with the chart's main branch passes values that the older chart in production rejects.
4. Pass placeholders for values that the deployer injects, such as an account ID.
5. Check config that the chart can't parse, such as an app config file inside a values string, with the app itself. Start the real binary on the extracted config, with placeholder secrets and a timeout. The check passes when the app gets past its config check, such as at the first refused database connection. Stop the app there.

Run every environment, even after one fails, and exit nonzero at the end. One run then shows every broken environment, not only the first.

Let the check take local paths for the chart and the policies. You can then run it offline against a local checkout, such as when you change the chart and the app together.

## Pin and hold back

- Pin the chart version per cluster, not per app. A chart release then rolls out one cluster at a time.
- Let an app hold back one environment with an exact release tag, and a comment that gives the reason. Use policy to deny branches and floating tags there, because they move without a review.
- Keep formatters off a values file that a bot writes image tags into. A reformat makes the bot's next edit conflict.
- When an Argo CD app has several sources, tell the image bot which repo to write to.

## Workload traps

- **Shutdown:** set `terminationGracePeriodSeconds` longer than the `preStop` sleep plus the time the app takes to drain. Change all three together. Otherwise the kubelet kills the app while it still serves requests.
- **Long requests:** set the route's request and backend timeouts when responses stream for minutes. The gateway's default timeout cuts the stream off, and the app logs only an aborted request.
- **Values injected at pod creation:** a webhook injects some values, such as an IAM role ARN, only when a pod starts. Put a checksum of the source value in the pod template's annotations, so a change to the value rolls the pods.
- **Sidecars:** containers in a pod share one network namespace. Give each sidecar its own health and metrics ports, or two containers fight over one port.
