#!/usr/bin/env bash
# Smoke test for a built image: tests/smoke.sh <image> [platform]
# Expected versions come from the Dockerfile. Needs no IONOS account and no network.
set -euo pipefail

image=${1:?usage: smoke.sh <image> [platform]}
platform=${2:-}
dir=$(cd "$(dirname "$0")" && pwd)
dockerfile=$dir/../Dockerfile

caddy_version=v$(sed -nE 's/^FROM caddy:([0-9.]+)@.*/\1/p' "$dockerfile")
ionos_version=$(sed -nE 's/^ARG IONOS_VERSION=(.+)$/\1/p' "$dockerfile")

args=(--pull=never)
[ -z "$platform" ] || args+=(--platform "$platform")
mount=(-v "$dir/Caddyfile:/etc/caddy/Caddyfile:ro")

container=
cleanup() { [ -z "$container" ] || docker rm -f "$container" >/dev/null; }
trap cleanup EXIT

failed=0
check() { # check <description> <command...>
  local desc=$1 out
  shift
  if out=$("$@" 2>&1); then
    echo "ok   - $desc"
  else
    echo "FAIL - $desc"
    printf '%s\n' "$out" | sed 's/^/       /'
    failed=1
  fi
}

# Prints the output as well, so that a failed check shows what was found instead
contains() { # contains <regex> <command...>
  local regex=$1 out
  shift
  out=$("$@" 2>&1) || { printf '%s\n' "$out"; return 1; }
  printf '%s\n' "$out"
  grep -qE -- "$regex" <<<"$out"
}

run() { docker run --rm "${args[@]}" "$@"; }

serves() {
  local _
  for _ in $(seq 30); do
    if [ "$(docker exec "$container" wget -qO- http://127.0.0.1:8080 2>/dev/null)" = "caddy-ionos works" ]; then
      return 0
    fi
    sleep 1
  done
  docker logs "$container"
  return 1
}

check "caddy is $caddy_version" \
  contains "^${caddy_version//./\\.}( |$)" run "$image" caddy version
check "the base image is $caddy_version too" \
  contains "^${caddy_version//./\\.}$" run "$image" printenv CADDY_VERSION
check "module dns.providers.ionos is ${ionos_version}" \
  contains "^dns\.providers\.ionos ${ionos_version//./\\.}$" run "$image" caddy list-modules --versions

if [ -n "$platform" ]; then
  IFS=/ read -r _ arch variant <<<"$platform"
  check "the binary is built for $arch" \
    contains "GOARCH=$arch$" run "$image" caddy build-info
  if [ "$arch" = arm ]; then
    check "the binary is built for arm$variant" \
      contains "GOARM=${variant#v}(,|$)" run "$image" caddy build-info
  fi
fi

check "the binary may bind privileged ports (cap_net_bind_service=p)" \
  contains "cap_net_bind_service=p$" run "$image" getcap /usr/bin/caddy
check "caddy runs without any capability (cap_drop: ALL)" \
  run --cap-drop ALL --security-opt no-new-privileges "$image" caddy version
check "caddy runs as an unprivileged user" \
  run --user 1000:1000 "$image" caddy version
check "a Caddyfile with the IONOS DNS challenge is valid" \
  run "${mount[@]}" -e IONOS_API_TOKEN=prefix.secret "$image" \
  caddy validate --config /etc/caddy/Caddyfile

check "the license texts are included" \
  run "$image" sh -ec 'cd /usr/share/licenses/caddy-ionos
    test -s go/LICENSE
    test -s github.com/caddyserver/caddy/v2@*/LICENSE
    test -s github.com/caddy-dns/ionos@*/LICENSE
    test -s github.com/libdns/ionos@*/LICENSE'

container=$(docker run -d "${args[@]}" "${mount[@]}" -e IONOS_API_TOKEN=prefix.secret \
  --network none "$image")
check "the default command serves HTTP" serves

exit "$failed"
