# Docker and OCI images

Use the standard OCI keys, unless the repo already uses others. Registries, scanners, and Renovate already read them.

| Key                                 | Value                                 |
| ----------------------------------- | ------------------------------------- |
| `org.opencontainers.image.source`   | URL of the repo that builds it        |
| `org.opencontainers.image.revision` | Full commit SHA                       |
| `org.opencontainers.image.version`  | Release version                       |
| `org.opencontainers.image.created`  | Build time, as RFC 3339               |
| `org.opencontainers.image.title`    | Short name                            |
| `org.opencontainers.image.licenses` | SPDX expression, such as `Apache-2.0` |

- **Set them in CI.** `docker/metadata-action` fills them in from the Git context. Pass its `labels` output to `docker/build-push-action`.
- **Keep fixed ones in the Dockerfile**, such as `title` and `source`. Put any `LABEL` that takes a build `ARG` last, because a changed value invalidates the cache for every step after it.
- **Labels or annotations:** a label is in the image config, so `docker inspect` shows it. An annotation is on the manifest, so registry tools can read it without the config. Set labels always. Add annotations, with `index` ones for a multi-platform image, when a registry or tool asks for them.
- **A base image's labels carry over.** Set your own `source`, `title`, and `version`, or your image claims to be its base.
- **Custom keys** take a reverse DNS prefix of a domain you own, such as `com.example.owner`. `com.docker.*`, `io.docker.*`, and `org.dockerproject.*` are reserved.
- **Leave deployment facts out**, such as `env`. One image runs in every environment, so label the container instead: `labels:` in Compose, or the pod in Kubernetes.

Check what shipped: `docker inspect --format '{{ json .Config.Labels }}' <image>`.
