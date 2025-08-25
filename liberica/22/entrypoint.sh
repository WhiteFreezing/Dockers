#!/bin/bash
set -euo pipefail

cd /home/container || { echo -e "\033[0;91m❌ Failed to change directory to /home/container\033[0m"; exit 1; }

# ===== Terminal / Colors =====
IS_TTY=false
[[ -t 1 ]] && IS_TTY=true

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; MAGENTA='\033[0;35m'; CYAN='\033[0;36m'
WHITE='\033[1;37m'; BOLD='\033[1m'; DIM='\033[2m'; RESET='\033[0m'

ICON_SUCCESS='✓'; ICON_ERROR='✗'; ICON_INFO='ℹ'; ICON_WARNING='⚠'

# ===== Safe commands fallback =====
WHOAMI=$(command -v whoami >/dev/null 2>&1 && whoami || echo "user-$(id -u)")
HOSTNAME=$(command -v hostname >/dev/null 2>&1 && hostname || echo "unknown-host")
UPTIME=$(command -v uptime >/dev/null 2>&1 && uptime -p | sed 's/^up //' || echo "unknown")
IP_ADDR=$(command -v ip >/dev/null 2>&1 && ip -4 route get 8.8.8.8 2>/dev/null | awk '{print $7; exit}' || echo "127.0.0.1")
CPU_CORES=$(command -v nproc >/dev/null 2>&1 && nproc || echo 0)
KERNEL=$(uname -r || echo "unknown")

# ===== Startup command =====
# Replace placeholders
: "${SERVER_MEMORY:=1024}"        # default 1GB
: "${SERVER_JARFILE:=purpur.jar}" # default jar
STARTUP=$(echo "$STARTUP" | sed -e "s/{{SERVER_MEMORY}}/$SERVER_MEMORY/" -e "s/{{SERVER_JARFILE}}/$SERVER_JARFILE/")

# Check if jar exists
if [[ ! -f "$SERVER_JARFILE" ]]; then
    echo -e "${RED}✗ Error: JAR file '$SERVER_JARFILE' not found in $(pwd)${RESET}"
    exit 1
fi
# ===== Loading animation =====
loading_indicator() {
    local msg="$1"; local duration="${2:-2}"
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local start=$SECONDS i=0
    if ! $IS_TTY; then echo "$ICON_INFO $msg"; sleep $duration; return; fi
    printf "%s %s" "${frames[0]}" "$msg"
    while (( SECONDS - start < duration )); do
        i=$(( (i+1) % ${#frames[@]} ))
        printf "\r%s %s" "${frames[$i]}" "$msg"
        sleep 0.08
    done
    printf "\r$ICON_SUCCESS %s\n" "$msg"
}

# ===== System diagnostics =====
mem_total_kb=$(awk '/MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
mem_avail_kb=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
mem_total=$((mem_total_kb / 1024)); mem_avail=$((mem_avail_kb / 1024))
mem_used=$((mem_total - mem_avail))
mem_pct=$(( mem_total>0 ? mem_used*100/mem_total : 0 ))

disk_usage_pct=$(df / 2>/dev/null | awk 'NR==2 {gsub("%",""); print $5}' || echo 0)

# ===== Banner =====
if $IS_TTY; then
    clear
    echo -e "${GREEN}╔══════════════════════════════════════════════════════╗${RESET}"
    echo -e "${GREEN}║ ⚡ ENTERPRISE CONTAINER FRAMEWORK v4.3.0 ⚡          ║${RESET}"
    echo -e "${GREEN}╠══════════════════════════════════════════════════════╣${RESET}"
    echo -e "${CYAN}║ User: ${WHOAMI} | Host: ${HOSTNAME} | Date: $(date +'%Y-%m-%d %H:%M:%S') ║${RESET}"
    echo -e "${CYAN}║ Container ID: ${HOSTNAME:0:12} | Kernel: ${KERNEL} | Uptime: ${UPTIME} ║${RESET}"
    echo -e "${CYAN}║ Memory: ${mem_used}MB/${mem_total}MB (${mem_pct}%) | CPU: ${CPU_CORES} | Disk: ${disk_usage_pct}% ║${RESET}"
    echo -e "${CYAN}║ IP: ${IP_ADDR}                                         ║${RESET}"
    echo -e "${GREEN}╚══════════════════════════════════════════════════════╝${RESET}"
fi

loading_indicator "Initializing Enterprise Container..." 3

echo -e "${ICON_INFO} Collecting system diagnostics..."
echo "Memory: ${mem_used}MB/${mem_total}MB (${mem_pct}%)"
echo "CPU Cores: ${CPU_CORES}"
echo "Disk Usage: ${disk_usage_pct}%"
echo "IP: ${IP_ADDR}"
echo "Kernel: ${KERNEL}"

echo -e "${ICON_INFO} Executing startup command: $STARTUP"
STARTUP_LOG="/tmp/container_startup.log"
eval "$STARTUP" &> "$STARTUP_LOG" &

echo -e "${ICON_INFO} Logs redirected to $STARTUP_LOG"
if $IS_TTY; then
    tail -f "$STARTUP_LOG"
fi

exit 0
