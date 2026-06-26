# Dockerized Java runtimes for Minecraft (Pterodactyl-ready)

Multi-arch (`linux/amd64`, `linux/arm64`) OCI images for running Minecraft
servers under [Pterodactyl Wings](https://pterodactyl.io). Built and signed
in CI, published to `ghcr.io/whitefreezing/java`.

[![build-and-push](https://github.com/WhiteFreezing/Dockers/actions/workflows/build.yml/badge.svg)](https://github.com/WhiteFreezing/Dockers/actions/workflows/build.yml)
[![lint](https://github.com/WhiteFreezing/Dockers/actions/workflows/lint.yml/badge.svg)](https://github.com/WhiteFreezing/Dockers/actions/workflows/lint.yml)

## Tags

| Vendor    | Versions                    | Tag pattern                                |
|-----------|-----------------------------|--------------------------------------------|
| Adoptium  | 8, 11, 17, 21, 22, 23, 24   | `ghcr.io/whitefreezing/java:adoptium-<N>`  |
| Corretto  | 8, 11, 17, 21, 22, 23, 24   | `ghcr.io/whitefreezing/java:corretto-<N>`  |
| Liberica  | 8, 11, 17, 21, 22, 23, 24   | `ghcr.io/whitefreezing/java:liberica-<N>`  |
| Zulu      | 8, 11, 17, 21, 22, 23, 24   | `ghcr.io/whitefreezing/java:zulu-<N>`      |

Each tag also exists with a date suffix (`adoptium-21-20260626`) and a short
commit-SHA suffix (`adoptium-21-abc1234`). Every image is signed with
[`cosign`](https://github.com/sigstore/cosign) keyless OIDC — verify:

```bash
cosign verify ghcr.io/whitefreezing/java:adoptium-21 \
  --certificate-identity-regexp 'https://github.com/WhiteFreezing/Dockers/.*' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

## What's inside

Every image:

- Pterodactyl-Wings-compatible: working dir `/home/container`, user `container`
  (uid/gid 1000), `STARTUP` env var with `{{SERVER_MEMORY}}` / `{{SERVER_JARFILE}}`
  expansion, `bash`/`curl`/`tar`/`procps`/`tzdata`/locales available.
- **`tini` as PID 1** — clean `SIGTERM` propagation, no zombie processes.
  `docker stop` triggers a graceful Minecraft shutdown instead of SIGKILL world
  corruption.
- Health-checked (`HEALTHCHECK CMD java -version`).
- Locale: `C.UTF-8`. Override at run time if a mod needs `en_US.UTF-8` — it's
  pre-generated.
- Labelled with `org.opencontainers.image.*` (source, revision, vendor,
  build-date) so `docker inspect` actually tells you what's inside.
- Multi-arch (`amd64`, `arm64`), so the same tag works on x86 nodes and RPi.

The user-facing JRE flavour is intentionally minimal:
`-jre-jammy` for Adoptium, `-jre` for Zulu/Liberica. ~200 MB smaller than `-jdk`
variants — Minecraft servers don't need `javac`. Plugin compilation should
happen on a build host, not inside the runtime container.

## Using with Pterodactyl

Set your egg's `image` to the desired tag, e.g. for a Paper 1.20 server on
Java 21:

```
ghcr.io/whitefreezing/java:adoptium-21
```

`STARTUP` example (Paper):

```
java -Xms{{SERVER_MEMORY}}M -Xmx{{SERVER_MEMORY}}M -jar {{SERVER_JARFILE}} nogui
```

## Local build

```bash
make build VENDOR=adoptium JAVA=21    # one image for the host arch
make test  VENDOR=adoptium JAVA=21    # smoke-test java -version + tini + user
make build-all                        # the full 28-image matrix
make lint                             # hadolint + shellcheck (CI parity)
make push  VENDOR=adoptium JAVA=21    # build + push multi-arch to GHCR
```

`make help` lists every target.

## Adding a new Java version

Edit `versions.json`, push, CI does the rest. There are no per-vendor or
per-version Dockerfiles — one `templates/Dockerfile` is parameterised via
build args, the matrix is generated from `versions.json` at CI time.

## Repository layout

```
Dockers/
├── .github/
│   ├── workflows/
│   │   ├── build.yml          # multi-arch GHCR build + cosign + Trivy
│   │   └── lint.yml           # hadolint + shellcheck + jq schema check
│   └── dependabot.yml         # weekly action + Dockerfile FROM bumps
├── templates/
│   └── Dockerfile             # the one parameterised Dockerfile
├── entrypoint.sh              # the one signal-safe entrypoint
├── versions.json              # matrix source of truth
├── Makefile                   # local build parity with CI
├── .dockerignore
├── .gitignore
├── LICENSE                    # MIT
└── README.md
```

## Why this design

The previous layout had 28 hand-maintained Dockerfiles (4 vendors × 7
versions) and 28 byte-identical `entrypoint.sh` copies. Any fix meant 28 file
edits. The build also couldn't run — Dockerfiles referenced
`install_packages.sh` and `tmp/` that didn't exist in the repo, and the
`container` user was never actually created in any base image.

This rewrite collapses all of that into:

- **1** Dockerfile (parameterised via `ARG BASE_IMAGE`)
- **1** entrypoint (signal-safe, no `eval`, no backgrounded JVM)
- **1** matrix manifest (`versions.json` — add a row, get a new image)
- **multi-arch GHCR CI** with layer cache, cosign signing, weekly CVE rebuild

60 source files → 11.

## License

MIT — see [`LICENSE`](LICENSE).
