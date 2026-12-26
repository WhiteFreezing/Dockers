# syntax=docker/dockerfile:1.7
ARG BASE_IMAGE
FROM ${BASE_IMAGE} AS runtime

ARG VENDOR
ARG JAVA_VERSION
ARG BUILD_DATE
ARG VCS_REF

LABEL org.opencontainers.image.title="java-${VENDOR}-${JAVA_VERSION}" \
      org.opencontainers.image.description="${VENDOR} JDK ${JAVA_VERSION} for Pterodactyl" \
      org.opencontainers.image.source="https://github.com/WhiteFreezing/Dockers" \
      org.opencontainers.image.url="https://github.com/WhiteFreezing/Dockers" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.vendor="whitefreezing" \
      org.opencontainers.image.authors="whitefreezing@gmail.com" \
      org.opencontainers.image.created="${BUILD_DATE}" \
      org.opencontainers.image.revision="${VCS_REF}" \
      org.opencontainers.image.base.name="${BASE_IMAGE}"

ENV DEBIAN_FRONTEND=noninteractive \
    LC_ALL=C.UTF-8 \
    LANG=C.UTF-8 \
    LANGUAGE=C.UTF-8 \
    TZ=Etc/UTC \
    USER=container \
    HOME=/home/container \
    IMAGE_VENDOR=${VENDOR} \
    IMAGE_JAVA_VERSION=${JAVA_VERSION}

RUN set -eux; \
    if command -v apt-get >/dev/null 2>&1; then \
      apt-get update; \
      apt-get install -y --no-install-recommends \
        ca-certificates curl tini tzdata locales iproute2 procps tar zstd; \
      if [ -f /etc/locale.gen ]; then \
        sed -i -e 's/# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen; \
        locale-gen; \
      fi; \
      rm -rf /var/lib/apt/lists/*; \
    elif command -v dnf >/dev/null 2>&1; then \
      dnf install -y --allowerasing ca-certificates curl tar gzip tzdata iproute procps-ng which shadow-utils findutils glibc-langpack-en; \
      dnf clean all; \
      rm -rf /var/cache/dnf; \
    elif command -v yum >/dev/null 2>&1; then \
      yum install -y ca-certificates curl tar gzip tzdata iproute procps-ng which shadow-utils glibc-langpack-en; \
      yum clean all; \
      rm -rf /var/cache/yum; \
    elif command -v microdnf >/dev/null 2>&1; then \
      microdnf install -y ca-certificates curl tar gzip tzdata iproute procps-ng shadow-utils; \
      microdnf clean all; \
    fi

RUN set -eux; \
    EXISTING=$(getent passwd 1000 | cut -d: -f1 || true); \
    if [ -n "${EXISTING}" ] && [ "${EXISTING}" != "container" ]; then \
      userdel -r "${EXISTING}" 2>/dev/null || true; \
    fi; \
    if ! id container >/dev/null 2>&1; then \
      groupadd -g 1000 container 2>/dev/null || true; \
      useradd  -u 1000 -g 1000 -m -d /home/container -s /bin/bash container; \
    fi; \
    install -d -o container -g container -m 0755 /home/container

RUN set -eux; \
    if [ ! -x /usr/bin/tini ] && [ ! -x /sbin/tini ]; then \
      arch="$(uname -m)"; case "$arch" in \
        x86_64)  TINI_ARCH=amd64 ;; \
        aarch64) TINI_ARCH=arm64 ;; \
        armv7l)  TINI_ARCH=armhf ;; \
        *) echo "unsupported arch $arch" >&2; exit 1 ;; \
      esac; \
      curl -fsSL "https://github.com/krallin/tini/releases/download/v0.19.0/tini-static-${TINI_ARCH}" -o /usr/bin/tini; \
      chmod +x /usr/bin/tini; \
    fi

COPY --chown=root:root --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh

USER container
WORKDIR /home/container

HEALTHCHECK --interval=30s --timeout=10s --start-period=20s --retries=3 \
  CMD java -version >/dev/null 2>&1 || exit 1

STOPSIGNAL SIGTERM

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
