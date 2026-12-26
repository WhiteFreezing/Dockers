# whitefreezing/Dockers

[![build-and-push](https://github.com/WhiteFreezing/Dockers/actions/workflows/build.yml/badge.svg)](https://github.com/WhiteFreezing/Dockers/actions/workflows/build.yml)
[![build-stacks](https://github.com/WhiteFreezing/Dockers/actions/workflows/build-stacks.yml/badge.svg)](https://github.com/WhiteFreezing/Dockers/actions/workflows/build-stacks.yml)
[![lint](https://github.com/WhiteFreezing/Dockers/actions/workflows/lint.yml/badge.svg)](https://github.com/WhiteFreezing/Dockers/actions/workflows/lint.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Multi-arch (`linux/amd64`, `linux/arm64`) container images for Minecraft
servers, Node.js apps and Python apps under [Pterodactyl Wings](https://pterodactyl.io).
Built, cosign-signed and pushed weekly to GHCR.

| Package                                | Versions                              |
|----------------------------------------|---------------------------------------|
| `ghcr.io/whitefreezing/java`           | 41 vendor+version combos              |
| `ghcr.io/whitefreezing/nodejs`         | 20, 22, 24, 26                        |
| `ghcr.io/whitefreezing/python`         | 3.11, 3.12, 3.13, 3.14, 3.15          |

## Tags

| Vendor          | Versions                          |
|-----------------|-----------------------------------|
| `adoptium`      | 8, 11, 17, 21, 25, 26             |
| `corretto`      | 8, 11, 17, 21, 25                 |
| `liberica`      | 8, 11, 17, 21, 24, 25, 26         |
| `zulu`          | 8, 11, 17, 21, 23, 24, 25, 26     |
| `graalvm`       | 17, 21, 23, 25                    |
| `semeru`        | 11, 17, 21, 25                    |
| `microsoft`     | 11, 17, 21, 25                    |
| `sapmachine`    | 17, 21, 25                        |

Each tag also publishes a date variant (`adoptium-21-20260627`) and a
short-commit variant (`adoptium-21-abc1234`).

| Java | Use for                              |
|------|--------------------------------------|
| 26   | Short-term release                    |
| 25   | LTS, required by Minecraft 26.1+      |
| 21   | LTS, Minecraft 1.20.5 – 1.21.x        |
| 17   | Paper 1.18 – 1.20.4, Fabric 1.17+     |
| 11   | Paper / Spigot 1.17.x                 |
| 8    | Legacy 1.16 and older                 |

## Quick start (Pterodactyl)

Add the tag to your egg's `docker_images`:

```json
"docker_images": {
    "ghcr.io/whitefreezing/java:adoptium-21": "ghcr.io/whitefreezing/java:adoptium-21"
}
```

Use Aikar's flags for Paper / Purpur:

```
java -Xms128M -XX:MaxRAMPercentage=95.0 -XX:+UseG1GC \
     -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 \
     -XX:+UnlockExperimentalVMOptions -XX:+AlwaysPreTouch \
     -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 \
     -XX:G1HeapRegionSize=8M -XX:+DisableExplicitGC \
     -jar {{SERVER_JARFILE}} nogui
```

Or generate them: `./scripts/aikar-flags.sh 4096 server.jar`.

## Eggs

Import-ready Pterodactyl eggs in `examples/pterodactyl/`:

| File              | Type             |
|-------------------|------------------|
| `egg-paper.json`         | PaperMC server         |
| `egg-purpur.json`        | PurpurMC server        |
| `egg-velocity.json`      | Velocity proxy         |
| `egg-bungeecord.json`    | Waterfall / BungeeCord |
| `egg-fabric.json`        | Fabric                 |
| `egg-forge.json`         | Forge                  |
| `egg-neoforge.json`      | NeoForge               |
| `egg-nodejs-bot.json`    | Node.js application    |
| `egg-python-bot.json`    | Python application     |

Each MC egg lists multiple `docker_images` (Adoptium 17/21/25, GraalVM,
Semeru, Zulu) so users can switch JVM from the Pterodactyl UI without
re-importing.

## What's inside

- `tini` as PID 1 — clean SIGTERM forwarding, fast `docker stop`.
- `container` user (uid/gid 1000) — what Wings expects.
- `HEALTHCHECK` against the runtime (`java -version` / `node --version` /
  `python -c "import sys"`).
- OCI labels for `docker inspect`.
- Locale `C.UTF-8`; `en_US.UTF-8` pre-generated on Debian variants.
- Multi-arch (`amd64`, `arm64`).
- JRE variants by default (~200 MB smaller than `-jdk`).

Containers print a startup banner on boot with host, arch, runtime
version, server config and the resolved `STARTUP` line. Set
`QUIET_BOOT=1` to disable.

## Node.js + Python stacks

Single-Dockerfile-per-stack images for non-Java workloads:

```
ghcr.io/whitefreezing/nodejs:24     pnpm + yarn via corepack
ghcr.io/whitefreezing/python:3.14   pip + pipx + uv
```

Both run as `container` (uid 1000), `tini` PID 1, healthchecked,
multi-arch. Their entrypoints auto-install dependencies on first boot:

- Node: detects `pnpm-lock.yaml` / `yarn.lock` / `package-lock.json`,
  runs the right installer if `node_modules` is missing.
- Python: detects `requirements.txt` (pip) or `pyproject.toml` (uv).

Disable with `AUTO_INSTALL=0`.

## Image signing

Every push is signed with [`cosign`](https://github.com/sigstore/cosign)
keyless OIDC. Verify:

```bash
cosign verify ghcr.io/whitefreezing/java:adoptium-21 \
  --certificate-identity-regexp 'https://github.com/WhiteFreezing/Dockers/.*' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

## Local build

```bash
make build VENDOR=adoptium JAVA=21
make test  VENDOR=adoptium JAVA=21
make push  VENDOR=adoptium JAVA=21
make build-all
make help
```

`./scripts/matrix-preview.sh` prints what CI will build.

## Adding a new Java version or vendor

Edit `versions.json`, push. The `image` template must contain
`{version}`; CI substitutes it per Java release.

```json
"newvendor": {
  "title": "Some Vendor",
  "description": "Short description",
  "url": "https://example.com",
  "image": "vendorname/repo:{version}-jre",
  "versions": ["17", "21"]
}
```

## Memory tuning

Aikar's flags target heaps ≥ 8 GB. For smaller heaps:

| Heap        | Tuning                                                      |
|-------------|-------------------------------------------------------------|
| 2–4 GB      | Aikar, `G1NewSizePercent=30`, `G1MaxNewSizePercent=40`.     |
| 4–12 GB     | Default Aikar (`scripts/aikar-flags.sh`).                   |
| ≥ 12 GB     | Aikar huge-heap (`G1NewSizePercent=40`, `G1HeapRegionSize=16M`). |
| ≥ 32 GB     | Switch to ZGC (`-XX:+UseZGC -XX:+ZGenerational`).           |

OpenJ9 (Semeru) defaults are tuned for low-memory hosts:

```
java -Xshareclasses -Xquickstart -Xtune:virtualized -jar server.jar nogui
```

## Layout

```
Dockers/
├── .github/
│   ├── workflows/
│   │   ├── build.yml             Java matrix → ghcr.io/<owner>/java
│   │   ├── build-stacks.yml      Node.js + Python → ghcr.io/<owner>/{nodejs,python}
│   │   └── lint.yml              hadolint + shellcheck + jq schema
│   └── dependabot.yml
├── templates/
│   └── Dockerfile                parameterised Java Dockerfile
├── entrypoint.sh                 Java entrypoint
├── versions.json                 Java matrix
├── stacks/
│   ├── nodejs/                   Dockerfile + entrypoint
│   └── python/                   Dockerfile + entrypoint
├── examples/pterodactyl/         ready-to-import eggs
├── scripts/
│   ├── aikar-flags.sh
│   ├── download-paper.sh
│   └── matrix-preview.sh
├── Makefile
├── .dockerignore
├── .gitignore
├── LICENSE
└── README.md
```

## License

MIT. See [LICENSE](LICENSE).
