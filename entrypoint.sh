#!/usr/bin/env bash
# Pterodactyl Wings entrypoint for Java/Minecraft containers.
# - PID 1 is tini (set in Dockerfile ENTRYPOINT); this script execs the JVM.
# - $STARTUP comes from Wings; tokens are split safely, no `eval`.
set -Eeuo pipefail

cd /home/container

: "${STARTUP:?STARTUP env var is required (set by Pterodactyl Wings)}"
: "${SERVER_MEMORY:=1024}"
: "${SERVER_JARFILE:=server.jar}"

# Pterodactyl egg variable expansion. Only the two documented placeholders.
STARTUP="${STARTUP//\{\{SERVER_MEMORY\}\}/${SERVER_MEMORY}}"
STARTUP="${STARTUP//\{\{SERVER_JARFILE\}\}/${SERVER_JARFILE}}"

# Sanity: jar file exists where the server is about to look for it.
if [[ "${STARTUP}" == *.jar* && ! -f "${SERVER_JARFILE}" ]]; then
  printf '\033[0;31m[entrypoint] %s not found in %s\033[0m\n' \
    "${SERVER_JARFILE}" "$(pwd)" >&2
  exit 1
fi

# Compact, non-blocking startup banner. No spinners, no busy loops.
java_ver="$(java -version 2>&1 | head -n1 | tr -d '\r')"
printf '\033[0;32m[container]\033[0m java=%s mem=%sMB jar=%s\n' \
  "${java_ver}" "${SERVER_MEMORY}" "${SERVER_JARFILE}"
printf '\033[0;32m[container]\033[0m exec: %s\n' "${STARTUP}"

# Word-split STARTUP into an argv array — no eval, no shell injection.
# If you ever need shell features in STARTUP, you can opt into
# `exec bash -c "$STARTUP"` — but that's the only time eval-equivalent
# semantics belong here.
# shellcheck disable=SC2206
read -ra cmd <<<"${STARTUP}"
exec "${cmd[@]}"
