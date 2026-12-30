# OpenTelemetry, Prometheus, and logs

## Use the semantic convention name

Look up the name in the [attribute registry](https://opentelemetry.io/docs/specs/semconv/registry/attributes/) before you invent one, because backends build their service maps and dashboards on the standard names. Names also change between releases, so check the version the SDK uses.

In greenfield work, the house keys map to these resource attributes:

| House key | Resource attribute                                                                  |
| --------- | ----------------------------------------------------------------------------------- |
| `service` | `service.name`                                                                      |
| `env`     | `deployment.environment.name`                                                       |
| `owner`   | `service.namespace` when the team owns a group of services, else a custom attribute |
| `repo`    | `vcs.repository.url.full`                                                           |
| Version   | `service.version`                                                                   |
| Commit    | `vcs.ref.head.revision`                                                             |

- `deployment.environment` is deprecated. When data already has it, send both until the queries move over.
- `deployment.environment.name` has set values: `production`, `staging`, `development`, and `test`. Use one of them when it fits.
- `service.name` has to be unique within its `service.namespace`, and the same in every environment: `checkout`, not `checkout-prod`.
- `tier` and `category` have no standard name. Add them in the collector from the pod's labels, not in each app.

## Name a custom attribute

- Lowercase, with dots between namespaces and underscores inside a word group: `checkout.cart.item_count`.
- Start with your company, product, or service name, so a later standard name can't clash.
- `otel.` is reserved. Don't add your own names under a standard namespace, such as `http.` or `k8s.`.
- Use one type per name. A field that is a number in one service and a string in another breaks queries on both.
- Put the unit in the metric's unit field, not in its name.

## Put it at the right level

- **Resource:** true for the life of the process, such as service, version, and environment. Set it once, through `OTEL_SERVICE_NAME` and `OTEL_RESOURCE_ATTRIBUTES`, or the collector.
- **Span or log record:** about this one request, such as `user.id` or an order ID. High cardinality is fine here, and it's what makes a trace worth searching.
- **Metric:** a small, closed set of values. Every combination is a new time series.

On Kubernetes, the collector's `k8s_attributes` processor adds the `k8s.*` attributes, and can copy pod labels through `extract.labels`. The OpenTelemetry operator reads annotations with the `resource.opentelemetry.io/` prefix, such as `resource.opentelemetry.io/service.name`. It uses `app.kubernetes.io/` labels only when `defaults.useLabelsForResourceAttributes` is on.

## Prometheus metrics

- Name labels in `snake_case`, matching `[a-zA-Z_][a-zA-Z0-9_]*`, with an underscore for each dot: `service.name` becomes `service_name`. `__` is reserved.
- Keep IDs, email addresses, full URLs, and error text out. Use the route template, `/users/{id}`, not the path.
- Any label change, an added one included, starts new series. Graphs and alerts across the change break, so say so.
- Leave the label's name out of the metric's name.
- kube-state-metrics doesn't export Kubernetes labels until you list them in `metricLabelsAllowlist`. Join on `kube_pod_labels` instead of adding them to every metric.

## Log streams

In Loki and VictoriaLogs, stream fields work like metric labels: few, and with few values, such as namespace, app, and container. Put trace IDs, user IDs, and request paths in the log body or structured metadata.
