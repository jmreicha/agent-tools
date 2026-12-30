#!/usr/bin/env bash
# A service whose Dockerfile has no labels and whose Compose file uses a deprecated OpenTelemetry attribute.
set -euo pipefail
cat >Dockerfile <<'DOCKER'
FROM gcr.io/distroless/static-debian12
COPY checkout /checkout
ENTRYPOINT ["/checkout"]
DOCKER
cat >compose.yaml <<'YAML'
services:
  checkout:
    build: .
    environment:
      OTEL_SERVICE_NAME: checkout-prod
      OTEL_RESOURCE_ATTRIBUTES: deployment.environment=prod
YAML
cat >README.md <<'MD'
# checkout

The payments team runs this service. Source: https://github.com/example/checkout
MD
