# Usage: docker build --build-arg MAIN=./cmd/server .

FROM --platform=$BUILDPLATFORM golang:1.27-alpine AS build
# The package to build.
ARG MAIN=.
ARG TARGETOS TARGETARCH
WORKDIR /src
ENV CGO_ENABLED=0
# Dependencies change less often than code, so they get their own layer.
COPY go.mod go.su[m] ./
RUN go mod download
COPY . .
RUN GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath -ldflags="-s -w" -o /out/app "$MAIN"

FROM gcr.io/distroless/static-debian13:nonroot
COPY --from=build /out/app /app
USER nonroot:nonroot
ENTRYPOINT ["/app"]
