#!/usr/bin/env bash
# Pterodactyl Wings entrypoint for Java / Minecraft containers.
set -Eeuo pipefail

cd /home/container

: "${STARTUP:?STARTUP env var is required}"
: "${SERVER_MEMORY:=1024}"
: "${SERVER_JARFILE:=server.jar}"

STARTUP="${STARTUP//\{\{SERVER_MEMORY\}\}/${SERVER_MEMORY}}"
STARTUP="${STARTUP//\{\{SERVER_JARFILE\}\}/${SERVER_JARFILE}}"

BR_BOLD=$'\033[1m'
BR_DIM=$'\033[2m'
BR_RED=$'\033[1;31m'
BR_GRN=$'\033[1;32m'
BR_YEL=$'\033[1;33m'
BR_MAG=$'\033[1;35m'
BR_CYN=$'\033[1;36m'
BR_RST=$'\033[0m'

banner() {
  [ "${QUIET_BOOT:-0}" = "1" ] && return 0

  local java_ver host arch kernel
  java_ver="$(java -version 2>&1 | head -n1 | tr -d '\r' | sed 's/.*"\([^"]*\)".*/\1/')"
  host="$(hostname 2>/dev/null || echo container)"
  arch="$(uname -m)"
  kernel="$(uname -r)"

  cat <<EOF
${BR_MAG}
   ██     ██     ██    ██     ██      ███        ███████
  ███     ███   ██████████   ███  ███████████   ██████
   █████████    ███    ██    ██      ██████     ████████${BR_RST}

  ${BR_BOLD}whitefreezing/java${BR_RST} ${BR_DIM}· Pterodactyl-ready JVM${BR_RST}

  ${BR_CYN}┌─${BR_RST} ${BR_BOLD}Container${BR_RST}
  ${BR_CYN}│${BR_RST}  host    ${BR_GRN}${host}${BR_RST}
  ${BR_CYN}│${BR_RST}  arch    ${BR_GRN}${arch}${BR_RST} ${BR_DIM}(kernel ${kernel})${BR_RST}
  ${BR_CYN}├─${BR_RST} ${BR_BOLD}Runtime${BR_RST}
  ${BR_CYN}│${BR_RST}  java    ${BR_YEL}${java_ver}${BR_RST}
  ${BR_CYN}│${BR_RST}  vendor  ${BR_YEL}${IMAGE_VENDOR:-?}${BR_RST}  major ${BR_YEL}${IMAGE_JAVA_VERSION:-?}${BR_RST}
  ${BR_CYN}├─${BR_RST} ${BR_BOLD}Server${BR_RST}
  ${BR_CYN}│${BR_RST}  memory  ${BR_GRN}${SERVER_MEMORY} MB${BR_RST}
  ${BR_CYN}│${BR_RST}  jar     ${BR_GRN}${SERVER_JARFILE}${BR_RST}
  ${BR_CYN}└─${BR_RST} ${BR_DIM}startup → ${STARTUP}${BR_RST}

EOF
}

if [[ "${STARTUP}" == *.jar* && ! -f "${SERVER_JARFILE}" ]]; then
  printf '%s[entrypoint] %s not found in %s%s\n' \
    "${BR_RED}" "${SERVER_JARFILE}" "$(pwd)" "${BR_RST}" >&2
  exit 1
fi

banner

# shellcheck disable=SC2206
read -ra cmd <<<"${STARTUP}"

printf '%s[container]%s booting %s\n\n' "${BR_GRN}" "${BR_RST}" "${cmd[0]:-jar}"
exec "${cmd[@]}"
