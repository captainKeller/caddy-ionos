# The builder runs on the native platform and cross-compiles: no emulation, fast builds.
# Keep both caddy tags on the same version; the builder image sets CADDY_VERSION for xcaddy.
FROM --platform=$BUILDPLATFORM caddy:2.11.9-builder@sha256:8e55b867a920d1aa86d7889e73a4e06740443d6d8d7c85580f648af860c6169c AS builder

# renovate: datasource=go depName=github.com/caddy-dns/ionos
ARG IONOS_VERSION=v1.3.0

ARG TARGETOS TARGETARCH TARGETVARIANT
# xcaddy would set +ep, which makes the binary unusable with cap_drop: ALL.
# +p is what the official image uses.
RUN GOOS=$TARGETOS GOARCH=$TARGETARCH GOARM=${TARGETVARIANT#v} XCADDY_SETCAP=0 \
      xcaddy build --with "github.com/caddy-dns/ionos@${IONOS_VERSION}" --output /usr/bin/caddy \
    && setcap cap_net_bind_service=+p /usr/bin/caddy

FROM caddy:2.11.9@sha256:ba5419d52b77fc3e52d78418342ed27f009d9d36dbae790d12a5dfbbde1b4ab7
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
