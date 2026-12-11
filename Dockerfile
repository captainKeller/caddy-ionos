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

# Collect the license texts of Go and of every module compiled into the binary
RUN <<'EOF'
set -eu
mods=$(go env GOMODCACHE)
out=/usr/share/licenses/caddy-ionos
mkdir -p "$out/go"
cp "$(go env GOROOT)/LICENSE" "$out/go/"
go version -m /usr/bin/caddy > /tmp/modules
awk '$1 == "dep" { print $2 "@" $3 }' /tmp/modules | while read -r mod; do
  # The module cache spells an upper-case letter as ! plus the lower-case one
  src=$mods/$(echo "$mod" | sed 's/[A-Z]/!&/g' | tr A-Z a-z)
  cd "$src"
  files=$(find . -type f \( -iname 'licen[sc]e*' -o -iname 'copying*' -o -iname 'notice*' -o -iname 'copyright*' \) ! -name '*.go')
  [ -n "$files" ] || { echo "no license file in $mod" >&2; exit 1; }
  echo "$files" | while read -r file; do
    mkdir -p "$out/$mod/$(dirname "$file")"
    cp "$file" "$out/$mod/$file"
  done
done
EOF

FROM caddy:2.11.9@sha256:ba5419d52b77fc3e52d78418342ed27f009d9d36dbae790d12a5dfbbde1b4ab7
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
COPY --from=builder /usr/share/licenses/caddy-ionos /usr/share/licenses/caddy-ionos
