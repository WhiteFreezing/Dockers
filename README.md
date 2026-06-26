# `whitefreezing/Dockers` — Pterodactyl-ready container images

[![build-and-push](https://github.com/WhiteFreezing/Dockers/actions/workflows/build.yml/badge.svg)](https://github.com/WhiteFreezing/Dockers/actions/workflows/build.yml)
[![build-stacks](https://github.com/WhiteFreezing/Dockers/actions/workflows/build-stacks.yml/badge.svg)](https://github.com/WhiteFreezing/Dockers/actions/workflows/build-stacks.yml)
[![lint](https://github.com/WhiteFreezing/Dockers/actions/workflows/lint.yml/badge.svg)](https://github.com/WhiteFreezing/Dockers/actions/workflows/lint.yml)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Multi-arch (`linux/amd64`, `linux/arm64`) OCI images for running **Minecraft
servers + Node.js apps + Python apps** under [Pterodactyl Wings](https://pterodactyl.io)
— or anywhere else. Three GHCR packages, signed in CI with cosign, weekly
rebuilds for CVE rollup:

| Package                                | What it is                                                | Versions                              |
|----------------------------------------|-----------------------------------------------------------|---------------------------------------|
| `ghcr.io/whitefreezing/java`           | Minecraft-ready JVMs (9 vendors)                          | 36 images (LTS × all vendors)         |
| `ghcr.io/whitefreezing/nodejs`         | Node.js runtime with pnpm + yarn pre-installed            | 18, 20, 22, 24                        |
| `ghcr.io/whitefreezing/python`         | Python with pip + pipx + uv pre-installed                 | 3.11, 3.12, 3.13                      |

Plus **8 ready-to-import Pterodactyl eggs** in `examples/pterodactyl/`:
Paper, Purpur, Velocity, Fabric, Forge, NeoForge, Waterfall, Node.js bot,
Python bot.

---

## 📦 Tags

Every image is named `ghcr.io/whitefreezing/java:<vendor>-<version>`. Tags
also get a date variant (`adoptium-21-20260627`) and a short-commit variant
(`adoptium-21-abc1234`) for reproducibility.

| Vendor          | Versions                          | When to pick                                                  |
|-----------------|-----------------------------------|---------------------------------------------------------------|
| **adoptium**    | 8, 11, 17, 21, 23, 24, 25         | Default. TCK-certified reference build, biggest community.    |
| **corretto**    | 8, 11, 17, 21, 24, 25             | If you want Amazon's quarterly security cadence.              |
| **liberica**    | 8, 11, 17, 21, 24, 25             | Widest arch support including 32-bit ARM.                     |
| **zulu**        | 8, 11, 17, 21, 23, 24, 25         | Long LTS history; Azul backports.                             |
| **graalvm**     | 17, 21, 23, 25                    | AOT compiler, native-image, faster startup on plugin-heavy.   |
| **semeru**      | 8, 11, 17, 21                     | IBM OpenJ9 — lower memory footprint than HotSpot.             |
| **microsoft**   | 11, 17, 21                        | Azure-tuned HotSpot; identical to Adoptium for most workloads.|
| **sapmachine**  | 11, 17, 21, 24, 25                | Conservative, enterprise-grade.                               |
| **dragonwell**  | 8, 11, 17, 21                     | High-concurrency proxies — Wisp coroutines, JWarmup.          |

**Don't know which to pick?** Use `adoptium-21`.

### Java version cheatsheet

| Java | Status (mid-2026)        | Use for                              |
|------|--------------------------|--------------------------------------|
| 25   | LTS, current             | Anything new — 1.21.x Paper / Purpur |
| 24   | non-LTS                   | Bleeding edge, drop in 6 months      |
| 23   | non-LTS                   | Same                                 |
| 21   | LTS, recommended baseline | Paper 1.20.5+, Fabric 1.20+          |
| 17   | LTS                       | Paper 1.18 – 1.20.4, Fabric 1.17+    |
| 11   | LTS                       | Paper / Spigot 1.17.x                |
| 8    | LTS (long tail)           | Legacy 1.16 and older                |

---

## ⚡ Quick start (Pterodactyl)

1. **Pick a tag** from the table above. For modern Paper / Purpur, use
   `ghcr.io/whitefreezing/java:adoptium-21`.

2. **In your egg's `docker_images`**, list the tag:

   ```json
   "docker_images": {
       "ghcr.io/whitefreezing/java:adoptium-21": "ghcr.io/whitefreezing/java:adoptium-21"
   }
   ```

3. **Use a sensible `STARTUP`.** For Paper / Purpur with [Aikar's flags](https://docs.papermc.io/paper/aikars-flags):

   ```
   java -Xms128M -XX:MaxRAMPercentage=95.0 -XX:+UseG1GC \
        -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 \
        -XX:+UnlockExperimentalVMOptions -XX:+AlwaysPreTouch \
        -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 \
        -XX:G1HeapRegionSize=8M -XX:+DisableExplicitGC \
        -jar {{SERVER_JARFILE}} nogui
   ```

   Or generate them on the host: `./scripts/aikar-flags.sh 4096 server.jar`.

4. **Done.** The image creates `container` (uid 1000), runs as it, has `tini`
   as PID 1, and `STOPSIGNAL SIGTERM` — `docker stop` triggers a graceful
   Minecraft shutdown instead of SIGKILL world corruption.

### Ready-made eggs

Nine import-ready Pterodactyl eggs in `examples/pterodactyl/`:

| File                                                          | Type            | Notes                                  |
|---------------------------------------------------------------|-----------------|----------------------------------------|
| [`egg-paper.json`](examples/pterodactyl/egg-paper.json)           | Minecraft server | PaperMC + auto-download latest + Aikar flags |
| [`egg-purpur.json`](examples/pterodactyl/egg-purpur.json)         | Minecraft server | PurpurMC fork                          |
| [`egg-velocity.json`](examples/pterodactyl/egg-velocity.json)     | Proxy           | Velocity (recommended)                 |
| [`egg-bungeecord.json`](examples/pterodactyl/egg-bungeecord.json) | Proxy           | Waterfall / BungeeCord (legacy)        |
| [`egg-fabric.json`](examples/pterodactyl/egg-fabric.json)         | Modded MC       | Fabric + installer                     |
| [`egg-forge.json`](examples/pterodactyl/egg-forge.json)           | Modded MC       | Forge installer                        |
| [`egg-neoforge.json`](examples/pterodactyl/egg-neoforge.json)     | Modded MC       | NeoForge — current community fork       |
| [`egg-nodejs-bot.json`](examples/pterodactyl/egg-nodejs-bot.json) | Node.js app     | Discord bots, APIs, anything `node`     |
| [`egg-python-bot.json`](examples/pterodactyl/egg-python-bot.json) | Python app      | Discord bots, FastAPI, ML scripts       |

Each MC egg lists multiple `docker_images` (Adoptium 17/21, GraalVM, Semeru)
so users can switch JVM from the Pterodactyl UI without re-importing.

### Custom boot banner

Every container prints a branded ANSI startup banner with container info,
runtime version, server config, and the resolved STARTUP line — makes it
trivial to confirm at a glance what's running:

```
   ▄█     █▄     ▄█    █▄     ▄█      ███        ▄████████
  ███     ███   ███    ███   ███  ▀█████████▄   ███    ███
   ▀███▀███▀    ███    █▀    █▀      ▄████▀     ██████████

  whitefreezing/java · Pterodactyl-ready Minecraft JVM

  ┌─ Container
  │  host    abc123
  │  arch    x86_64 (kernel 6.8.0-…)
  ├─ Runtime
  │  java    21.0.5
  │  vendor  adoptium  major 21
  ├─ Server
  │  memory  4096 MB
  │  jar     paper-1.21.3-200.jar
  └─ startup → java -Xms128M -XX:MaxRAMPercentage=95.0 -XX:+UseG1GC …
```

Set `QUIET_BOOT=1` if you want clean logs (CI / pipelines).

---

## 🛠 What's inside every image

- **`tini` as PID 1** → clean SIGTERM forwarding. Survives `docker stop`.
- **`container` user (uid/gid 1000)** → matches Wings' expectations.
- **`HEALTHCHECK CMD java -version`** → JVM-agnostic liveness.
- **OCI labels** → `docker inspect` tells you the vendor, version, source
  commit, build date, base image.
- **Locale `C.UTF-8`** baked in; `en_US.UTF-8` pre-generated on Debian
  variants for mods that need it.
- **Multi-arch** (`amd64`, `arm64`) — the same tag works on x86 nodes and
  Raspberry Pi 5 / Ampere arm hosts.
- **JRE variants by default** (~200 MB smaller than full JDK). Switch to
  `-jdk` upstream tags by editing `versions.json` if you need `javac` inside
  the runtime (e.g. for ProtocolLib bytecode patching).

---

## 🔐 Image signing

Every push is signed with [`cosign`](https://github.com/sigstore/cosign)
keyless OIDC — Sigstore proves the image came from this GitHub Actions
workflow, no key management needed. Verify:

```bash
cosign verify ghcr.io/whitefreezing/java:adoptium-21 \
  --certificate-identity-regexp 'https://github.com/WhiteFreezing/Dockers/.*' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

A signed image will print its signature payload; an unsigned (or tampered)
one will exit non-zero. Wire this into your egg install script if you want
defense-in-depth against a compromised registry.

---

## 🧰 Local build

```bash
# Smallest possible loop — uses jq + versions.json to compute the base image
make build VENDOR=adoptium JAVA=21
make test  VENDOR=adoptium JAVA=21

# Multi-arch + push (you need `docker login ghcr.io` first)
make push  VENDOR=adoptium JAVA=21

# The whole 46-image matrix locally
make build-all
```

`make help` lists every target. `./scripts/matrix-preview.sh` prints what CI
will build before you push.

---

## 🆕 Adding a new Java version

Edit `versions.json` — append to the right vendor's `versions` array:

```diff
   "adoptium": {
     "image": "eclipse-temurin:{version}-jre-jammy",
-    "versions": ["8", "11", "17", "21", "23", "24", "25"]
+    "versions": ["8", "11", "17", "21", "23", "24", "25", "26"]
   },
```

Push to a branch → CI rebuilds the matrix, posts results to the PR. Merge →
the new tag appears on GHCR within minutes.

## 🆕 Adding a new vendor

Append a vendor block:

```json
"newvendor": {
  "title": "Some Vendor",
  "description": "What's special about this JVM",
  "url": "https://example.com",
  "image": "vendorname/repo:{version}-jre",
  "versions": ["17", "21"]
}
```

The `image` template must contain `{version}`. CI substitutes the version
for every entry in the array and the build proceeds — no other code changes
needed.

---

## 💾 Memory tuning

Aikar's flags target heaps **≥ 8 GB** for best results. For smaller heaps:

| Heap        | Recommendation                                              |
|-------------|-------------------------------------------------------------|
| < 2 GB      | Don't run a modern server. Use 1.16 + Java 11 on a VPS.     |
| 2 – 4 GB    | Aikar flags, `G1NewSizePercent=30`, `G1MaxNewSizePercent=40`. |
| 4 – 12 GB   | Default Aikar tuning — what `scripts/aikar-flags.sh` emits.  |
| ≥ 12 GB     | Aikar's "huge heap" tuning: `G1NewSizePercent=40`, `G1MaxNewSizePercent=50`, `G1HeapRegionSize=16M`. Generated automatically by the script. |
| ≥ 32 GB     | Consider switching from G1GC to **ZGC** or **Shenandoah** (Adoptium 21+). |

ZGC example for a 32 GB Paper server:

```
java -Xms32G -Xmx32G -XX:+UseZGC -XX:+ZGenerational \
  -XX:ZAllocationSpikeTolerance=5 \
  -jar server.jar nogui
```

OpenJ9 (Semeru) has its own tuning — its defaults are already great for
low-memory hosts:

```
java -Xshareclasses -Xquickstart -Xtune:virtualized -jar server.jar nogui
```

---

## 🟢 Node.js + 🐍 Python stacks

Separate single-Dockerfile-per-stack images for non-Java workloads:

```
ghcr.io/whitefreezing/nodejs:20     # Node 18, 20, 22, 24 — pnpm + yarn baked in
ghcr.io/whitefreezing/python:3.12   # Python 3.11, 3.12, 3.13 — pip + pipx + uv
```

Both follow the same pattern as the Java images — `container` user (uid 1000),
`tini` PID 1, `HEALTHCHECK`, branded boot banner, OCI labels. The Node and
Python entrypoints additionally **auto-install dependencies on first boot**:

- Node: detects `pnpm-lock.yaml` / `yarn.lock` / `package-lock.json` and runs
  the right installer if `node_modules` is missing.
- Python: detects `requirements.txt` (pip) or `pyproject.toml` (uv) and
  installs once, then marks `.deps-installed`.

Disable with `AUTO_INSTALL=0`.

Egg quick-start:

```
ghcr.io/whitefreezing/nodejs:20     STARTUP=node index.js
ghcr.io/whitefreezing/python:3.12   STARTUP=python main.py
```

See [`examples/pterodactyl/egg-nodejs-bot.json`](examples/pterodactyl/egg-nodejs-bot.json)
and [`egg-python-bot.json`](examples/pterodactyl/egg-python-bot.json) — both
clone a git repo on install and rely on the entrypoint's auto-install.

---

## 📚 Repository layout

```
Dockers/
├── .github/
│   ├── workflows/
│   │   ├── build.yml             # Java matrix → ghcr.io/<owner>/java
│   │   ├── build-stacks.yml      # Node.js + Python → ghcr.io/<owner>/{nodejs,python}
│   │   └── lint.yml              # hadolint + shellcheck + jq schema
│   └── dependabot.yml            # weekly action + Dockerfile FROM bumps
├── templates/
│   └── Dockerfile                # the one parameterised Java Dockerfile
├── entrypoint.sh                 # the Java entrypoint (signal-safe + banner)
├── versions.json                 # Java matrix source of truth
├── stacks/
│   ├── nodejs/                   # Dockerfile + entrypoint for Node.js
│   └── python/                   # Dockerfile + entrypoint for Python
├── examples/pterodactyl/         # 9 ready-to-import eggs
├── scripts/
│   ├── aikar-flags.sh            # generate Aikar's JVM flags for a heap size
│   ├── download-paper.sh         # fetch Paper jar by MC version
│   └── matrix-preview.sh         # preview the CI matrix locally
├── Makefile                      # `make help` for every target
├── .dockerignore
├── .gitignore
├── LICENSE                       # MIT
└── README.md
```

---

## 🏗 Why this design

The previous incarnation of this repo had:

- **28 hand-maintained Dockerfiles** (4 vendors × 7 versions) and 28
  byte-identical `entrypoint.sh` copies — any fix meant 28 file edits.
- **None of the Dockerfiles could build.** They `COPY install_packages.sh`
  and `COPY tmp` — neither existed in the repo, both were in `.gitignore`.
- **`templates/Dockerfile` started with `FROM_PLACEHOLDER`** — invalid
  syntax, templates never tested.
- **`USER container` everywhere, but the user was never created** in any of
  the four upstream base images.
- **The entrypoint backgrounded the JVM** and exited from PID 1 when not
  attached to a TTY — Pterodactyl restart-looped forever, world corruption
  on every `docker stop`.
- **README advertised CI/GHCR tags that didn't exist** — no workflow was
  ever checked in.

This rewrite collapses 60 source files into 11. The build matrix is
**data-driven** (`versions.json`). Adding a Java version or a new vendor is
one PR with a JSON edit; everything else is automated.

---

## 📄 License

MIT — see [`LICENSE`](LICENSE). Use these images however you like, including
on commercial Minecraft hosts.

If you're shipping a Pterodactyl panel and want to bake `whitefreezing/java`
as your default JVM source: go for it, no attribution required. A
[GitHub star](https://github.com/WhiteFreezing/Dockers) is appreciated.
