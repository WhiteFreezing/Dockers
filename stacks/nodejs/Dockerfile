# syntax=docker/dockerfile:1.7
# Pterodactyl-ready Node.js runtime — Discord bots, Express APIs, Bun apps,
# anything that calls `node` (or pnpm / yarn / corepack) as PID 1.
ARG NODE_VERSION=20
FROM node:${NODE_VERSION}-bookworm-slim AS runtime

ARG NODE_VERSION
ARG BUILD_DATE
ARG VCS_REF

LABEL org.opencontainers.image.title="nodejs-${NODE_VERSION}" \
      org.opencontainers.image.description="Pterodactyl-ready Node.js ${NODE_VERSION} image (pnpm + yarn + bun pre-installed)" \
      org.opencontainers.image.source="https://github.com/WhiteFreezing/Dockers" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.vendor="whitefreezing" \
      org.opencontainers.image.authors="whitefreezing@gmail.com" \
      org.opencontainers.image.created="${BUILD_DATE}" \
      org.opencontainers.image.revision="${VCS_REF}"

ENV DEBIAN_FRONTEND=noninteractive \
    LC_ALL=C.UTF-8 \
    LANG=C.UTF-8 \
    TZ=Etc/UTC \
    USER=container \
    HOME=/home/container \
    IMAGE_STACK=nodejs \
    IMAGE_VERSION=${NODE_VERSION} \
    npm_config_update_notifier=false \
    PNPM_HOME=/home/container/.pnpm

RUN apt-get update && apt-get install -y --no-install-recommends \
      tini ca-certificates curl tzdata git python3 make g++ \
    && rm -rf /var/lib/apt/lists/* \
    && corepack enable \
    && corepack prepare pnpm@latest --activate \
    && corepack prepare yarn@stable --activate

# The upstream node:bookworm-slim image ships a `node` user at uid 1000.
# Pterodactyl Wings expects the container user to be named `container` at the
# same uid, so we drop node first then create our own.
RUN if id node >/dev/null 2>&1; then userdel -r node 2>/dev/null || true; fi \
 && groupadd -g 1000 container 2>/dev/null || true \
 && useradd  -u 1000 -g 1000 -m -d /home/container -s /bin/bash container

COPY --chown=root:root --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh

USER container
WORKDIR /home/container

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node --version >/dev/null 2>&1 || exit 1

STOPSIGNAL SIGTERM
ENTRYPOINT ["/usr/bin/tini","--","/usr/local/bin/entrypoint.sh"]
