# caddy-ionos

[![build](https://github.com/captainKeller/caddy-ionos/actions/workflows/build.yml/badge.svg)](https://github.com/captainKeller/caddy-ionos/actions/workflows/build.yml)

The official [Caddy](https://caddyserver.com) image plus the
[IONOS DNS module](https://github.com/caddy-dns/ionos). With it, Caddy gets TLS certificates
through the DNS challenge: wildcard certificates work, and so do hosts that are not reachable
from the internet.

Unofficial; not affiliated with Caddy or IONOS.

```sh
docker pull ghcr.io/captainkeller/caddy-ionos:latest
```

Platforms: `linux/amd64`, `linux/arm64`, `linux/arm/v7`.

## Usage

Create an API key in the [IONOS developer portal](https://developer.hosting.ionos.com/keys).
The token is the public prefix and the secret, joined by a dot.

`.env`:

```sh
IONOS_API_TOKEN=prefix.secret
```

`conf/Caddyfile`:

```caddyfile
*.example.com {
	tls {
		dns ionos {env.IONOS_API_TOKEN}
	}

	@app host app.example.com
	handle @app {
		reverse_proxy app:8080
	}

	handle {
		abort
	}
}
```

`compose.yml`:

```yaml
services:
  caddy:
    image: ghcr.io/captainkeller/caddy-ionos:latest
    restart: unless-stopped
    env_file: .env
    ports:
      - "80:80"
      - "443:443"
      - "443:443/udp"
    volumes:
      - ./conf:/etc/caddy:ro
      - caddy_data:/data
      - caddy_config:/config

volumes:
  caddy_data:
  caddy_config:
```

Keep `/data`: it holds the certificates, and the CA limits how often new ones are issued.

An IONOS token can write to every zone of the account. See the
[module's README](https://github.com/caddy-dns/ionos#restricting-writes-to-zones) for
`allowed_zones`. Everything else works as in the
[official image](https://hub.docker.com/_/caddy).

## Tags

| Tag | Moves with |
|---|---|
| `2.11.9-ionos-1.3.0` | base image rebuilds only |
| `2.11.9` | module updates |
| `2.11`, `2` | Caddy updates within that version |
| `latest` | everything |

Every tag can be rebuilt when the base image gets security fixes. Pin a digest if you need the
exact same image.

## How it stays up to date

All versions are pinned in the [Dockerfile](Dockerfile).
[Renovate](https://docs.renovatebot.com) proposes updates; minor and patch updates are merged
once the tests pass on every platform. A push to `main` that changes the
image, its tests or the workflow publishes the image.

## Development

```sh
docker build -t caddy-ionos:test .
tests/smoke.sh caddy-ionos:test
```

A fork publishes to its own `ghcr.io/<owner>/<repo>`. To push to Docker Hub as well, set these
under *Settings → Secrets and variables → Actions*:

- variable `DOCKERHUB_USERNAME`
- secret `DOCKERHUB_TOKEN`, an access token with read and write permission

## License

The files in this repository are licensed under [MIT](LICENSE).

The image contains software under other licenses: Caddy (Apache-2.0), the IONOS module (MIT) and
the Go modules they use. The license texts are in `/usr/share/licenses/caddy-ionos`. The packages
of the base image come from [Alpine Linux](https://pkgs.alpinelinux.org/packages), some of them
under the GPL; Alpine publishes their [sources](https://gitlab.alpinelinux.org/alpine/aports).

Caddy and IONOS are trademarks of their respective owners.
