# caddy-ionos

[![build](https://github.com/captainKeller/caddy-ionos/actions/workflows/build.yml/badge.svg?branch=main)](https://github.com/captainKeller/caddy-ionos/actions/workflows/build.yml)
[![Docker Hub](https://img.shields.io/docker/v/captainkeller/caddy-ionos?sort=semver&logo=docker&logoColor=white&label=Docker%20Hub)](https://hub.docker.com/r/captainkeller/caddy-ionos)
[![Docker pulls](https://img.shields.io/docker/pulls/captainkeller/caddy-ionos?logo=docker&logoColor=white&label=pulls)](https://hub.docker.com/r/captainkeller/caddy-ionos)
[![image size](https://img.shields.io/docker/image-size/captainkeller/caddy-ionos/latest?logo=docker&logoColor=white&label=size)](https://hub.docker.com/r/captainkeller/caddy-ionos/tags)
[![GHCR](https://img.shields.io/badge/GHCR-caddy--ionos-blue?logo=github)](https://github.com/captainKeller/caddy-ionos/pkgs/container/caddy-ionos)
[![license](https://img.shields.io/github/license/captainKeller/caddy-ionos)](LICENSE)

The official [Caddy](https://caddyserver.com) image plus the
[IONOS DNS module](https://github.com/caddy-dns/ionos). With it, Caddy gets TLS certificates
through the DNS challenge: wildcard certificates work, and so do hosts that are not reachable
from the internet.

Unofficial; not affiliated with Caddy or IONOS.

Available on [Docker Hub](https://hub.docker.com/r/captainkeller/caddy-ionos) and the
[GitHub Container Registry](https://github.com/captainKeller/caddy-ionos/pkgs/container/caddy-ionos).

```sh
docker pull captainkeller/caddy-ionos:latest
# or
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
app.example.com {
	tls {
		dns ionos {env.IONOS_API_TOKEN}
	}
	reverse_proxy app:8080
}
```

`compose.yml`:

```yaml
services:
  caddy:
    image: captainkeller/caddy-ionos:latest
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

| Tag | What you get |
|---|---|
| `latest` | the newest Caddy |
| `2` | the newest Caddy 2.x |
| `2.11` | the newest Caddy 2.11.x |
| `2.11.9` | this Caddy version |
| `2.11.9-ionos-1.3.0` | this Caddy version with this version of the IONOS module |

## License

The files in this repository are licensed under [MIT](LICENSE). The image contains Caddy
(Apache-2.0), the IONOS module (MIT) and other open source software, including packages from
[Alpine Linux](https://gitlab.alpinelinux.org/alpine/aports). The license texts of Caddy and its
modules are in `/usr/share/licenses/caddy-ionos`.
