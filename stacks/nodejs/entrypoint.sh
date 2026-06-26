#!/usr/bin/env bash
# Pterodactyl Wings entrypoint for Node.js apps (Discord bots, Express APIs, etc.)
set -Eeuo pipefail
cd /home/container
: "${STARTUP:?STARTUP env var is required (set by Pterodactyl Wings)}"

# Branded boot banner — disable with QUIET_BOOT=1
BR_BOLD=$'\033[1m'; BR_DIM=$'\033[2m'; BR_RST=$'\033[0m'
BR_GRN=$'\033[1;32m'; BR_YEL=$'\033[1;33m'; BR_CYN=$'\033[1;36m'; BR_RED=$'\033[1;31m'

if [ "${QUIET_BOOT:-0}" != "1" ]; then
  cat <<EOF
${BR_GRN}
        ⬢⬢⬢⬢⬢⬢
       ⬢ node.js ⬢          whitefreezing/nodejs
        ⬢⬢⬢⬢⬢⬢            ${BR_DIM}Pterodactyl-ready Node runtime${BR_RST}${BR_GRN}
${BR_RST}
  ${BR_CYN}┌─${BR_RST} ${BR_BOLD}Runtime${BR_RST}
  ${BR_CYN}│${BR_RST}  node    ${BR_YEL}$(node -v 2>/dev/null)${BR_RST}    npm ${BR_YEL}$(npm -v 2>/dev/null)${BR_RST}    pnpm ${BR_YEL}$(pnpm -v 2>/dev/null || echo n/a)${BR_RST}
  ${BR_CYN}│${BR_RST}  major   ${BR_YEL}${IMAGE_VERSION:-?}${BR_RST}
  ${BR_CYN}├─${BR_RST} ${BR_BOLD}Container${BR_RST}
  ${BR_CYN}│${BR_RST}  cwd     ${BR_GRN}$(pwd)${BR_RST}
  ${BR_CYN}│${BR_RST}  user    ${BR_GRN}$(id -un)${BR_RST}
  ${BR_CYN}└─${BR_RST} ${BR_DIM}startup → ${STARTUP}${BR_RST}

EOF
fi

# Auto-install deps on first boot if package.json exists + node_modules missing
if [ -f package.json ] && [ ! -d node_modules ] && [ "${AUTO_INSTALL:-1}" = "1" ]; then
  printf '%s[install]%s package.json present, no node_modules — running install…\n' \
    "${BR_YEL}" "${BR_RST}"
  if [ -f pnpm-lock.yaml ];   then pnpm install --frozen-lockfile || pnpm install
  elif [ -f yarn.lock ];      then yarn install --frozen-lockfile  || yarn install
  elif [ -f package-lock.json ]; then npm ci || npm install
  else                          npm install
  fi
fi

# shellcheck disable=SC2206
read -ra cmd <<<"${STARTUP}"
printf '%s[container]%s booting %s…\n\n' "${BR_GRN}" "${BR_RST}" "${cmd[0]:-node}"
exec "${cmd[@]}"
