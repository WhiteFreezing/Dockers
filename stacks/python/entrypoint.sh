#!/usr/bin/env bash
# Pterodactyl Wings entrypoint for Python apps (bots, FastAPI, ML scripts).
set -Eeuo pipefail
cd /home/container
: "${STARTUP:?STARTUP env var is required (set by Pterodactyl Wings)}"

BR_BOLD=$'\033[1m'; BR_DIM=$'\033[2m'; BR_RST=$'\033[0m'
BR_GRN=$'\033[1;32m'; BR_YEL=$'\033[1;33m'; BR_CYN=$'\033[1;36m'; BR_BLU=$'\033[1;34m'

if [ "${QUIET_BOOT:-0}" != "1" ]; then
  cat <<EOF
${BR_BLU}
       ███╗   ██╗
       ████╗  ██║      python                    whitefreezing/python
       ██╔██╗ ██║                                ${BR_DIM}Pterodactyl-ready${BR_RST}${BR_BLU}
       ██║╚██╗██║      runtime
       ██║ ╚████║
       ╚═╝  ╚═══╝
${BR_RST}
  ${BR_CYN}┌─${BR_RST} ${BR_BOLD}Runtime${BR_RST}
  ${BR_CYN}│${BR_RST}  python  ${BR_YEL}$(python --version 2>&1 | awk '{print $2}')${BR_RST}    pip ${BR_YEL}$(pip --version 2>&1 | awk '{print $2}')${BR_RST}
  ${BR_CYN}│${BR_RST}  major   ${BR_YEL}${IMAGE_VERSION:-?}${BR_RST}    uv ${BR_YEL}$(uv --version 2>/dev/null | awk '{print $2}' || echo n/a)${BR_RST}
  ${BR_CYN}├─${BR_RST} ${BR_BOLD}Container${BR_RST}
  ${BR_CYN}│${BR_RST}  cwd     ${BR_GRN}$(pwd)${BR_RST}
  ${BR_CYN}│${BR_RST}  user    ${BR_GRN}$(id -un)${BR_RST}
  ${BR_CYN}└─${BR_RST} ${BR_DIM}startup → ${STARTUP}${BR_RST}

EOF
fi

# Auto-install requirements.txt / pyproject.toml on first boot
if [ "${AUTO_INSTALL:-1}" = "1" ]; then
  if [ -f requirements.txt ] && [ ! -f .deps-installed ]; then
    printf '%s[install]%s requirements.txt → pip install\n' "${BR_YEL}" "${BR_RST}"
    pip install --user -r requirements.txt && touch .deps-installed
  elif [ -f pyproject.toml ] && [ ! -f .deps-installed ]; then
    printf '%s[install]%s pyproject.toml → uv sync\n' "${BR_YEL}" "${BR_RST}"
    uv sync && touch .deps-installed
  fi
fi

# shellcheck disable=SC2206
read -ra cmd <<<"${STARTUP}"
printf '%s[container]%s booting %s…\n\n' "${BR_GRN}" "${BR_RST}" "${cmd[0]:-python}"
exec "${cmd[@]}"
