# syntax=docker/dockerfile:1.7
# Pterodactyl-ready Python runtime — Discord bots, FastAPI services, bots,
# ML scripts, anything with `pip install -r requirements.txt`.
ARG PYTHON_VERSION=3.12
FROM python:${PYTHON_VERSION}-slim-bookworm AS runtime

ARG PYTHON_VERSION
ARG BUILD_DATE
ARG VCS_REF

LABEL org.opencontainers.image.title="python-${PYTHON_VERSION}" \
      org.opencontainers.image.description="Pterodactyl-ready Python ${PYTHON_VERSION} (pip, pipx, uv pre-installed)" \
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
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    IMAGE_STACK=python \
    IMAGE_VERSION=${PYTHON_VERSION} \
    PATH=/home/container/.local/bin:$PATH

RUN apt-get update && apt-get install -y --no-install-recommends \
      tini ca-certificates curl git build-essential libffi-dev libssl-dev tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir pipx uv

RUN groupadd -g 1000 container || true \
 && useradd -u 1000 -g 1000 -m -d /home/container -s /bin/bash container

COPY --chown=root:root --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh

USER container
WORKDIR /home/container

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD python -c "import sys" >/dev/null 2>&1 || exit 1

STOPSIGNAL SIGTERM
ENTRYPOINT ["/usr/bin/tini","--","/usr/local/bin/entrypoint.sh"]
