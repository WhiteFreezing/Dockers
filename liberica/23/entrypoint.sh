#!/bin/bash
set -euo pipefail

cd /home/container || { echo -e "\033[0;91m❌\033[0m Failed to change directory to /home/container"; exit 1; }

# ============================================================================
# ENTERPRISE CONTAINER INITIALIZATION FRAMEWORK
# ============================================================================
# Version 4.3.0 | Fixed for bc-free memory calculations
# ============================================================================

# Terminal detection
IS_TTY=false
[[ -t 1 ]] && IS_TTY=true

# Colors
declare -A COLORS=(
    [primary]='\033[38;5;39m'
    [secondary]='\033[38;5;33m'
    [accent]='\033[38;5;45m'
    [success]='\033[38;5;42m'
    [warning]='\033[38;5;214m'
    [danger]='\033[38;5;202m'
    [info]='\033[38;5;38m'
    [text]='\033[38;5;252m'
    [dim]='\033[2m'
    [bold]='\033[1m'
    [reset]='\033[0m'
)

# Icons
declare -A ICONS=(
    [success]='✓'
    [warning]='⚠'
    [error]='✗'
    [info]='ℹ'
    [spinner]='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    [progress_fill]='█'
    [progress_empty]='░'
)

# Colorize function
colorize() {
    local style=$1
    local text=$2
    if $IS_TTY; then
        echo -ne "${COLORS[$style]}${text}${COLORS[reset]}"
    else
        echo -n "$text"
    fi
}

# Logging
log() {
    local level=$1
    local message=$2
    local timestamp
    timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    local icon color
    case $level in
        "INFO")    icon="${ICONS[info]}"; color="info" ;;
        "SUCCESS") icon="${ICONS[success]}"; color="success" ;;
        "WARNING") icon="${ICONS[warning]}"; color="warning" ;;
        "ERROR")   icon="${ICONS[error]}"; color="danger" ;;
        *)         icon=""; color="text" ;;
    esac
    if $IS_TTY; then
        echo -e "$(colorize $color "$icon") $(colorize dim "[$timestamp]") $(colorize $color "$message")"
    else
        echo "[$timestamp] [$level] $message"
    fi
}

# Loading indicator
loading_indicator() {
    local message="$1"
    local duration="${2:-2}"
    local start_time=$SECONDS
    if ! $IS_TTY; then
        log "INFO" "$message"
        sleep $duration
        return
    fi
    local i=0
    local frames=(${ICONS[spinner]})
    local frame_count=${#frames[@]}
    printf "$(colorize info "${frames[0]}") $(colorize text "$message")"
    while (( SECONDS - start_time < duration )); do
        i=$(( (i + 1) % frame_count ))
        printf "\r$(colorize info "${frames[$i]}") $(colorize text "$message")"
        sleep 0.08
    done
    printf "\r$(colorize success "${ICONS[success]}") $(colorize text "$message")\n"
}

# Progress bar
progress_bar() {
    local value=$1
    (( value < 0 )) && value=0
    (( value > 100 )) && value=100
    local width=28
    local filled=$((value * width / 100))
    local empty=$((width - filled))
    local color
    if (( value < 75 )); then color="success"
    elif (( value < 90 )); then color="warning"
    else color="danger"; fi
    local bar="["
    (( filled > 0 )) && bar+=$(printf "%${filled}s" | tr ' ' "${ICONS[progress_fill]}")
    (( empty > 0 )) && bar+=$(printf "%${empty}s" | tr ' ' "${ICONS[progress_empty]}")
    bar+="] $(colorize $color "${value}%%")"
    echo "$bar"
}

# System diagnostics
get_system_diagnostics() {
    # Memory
    mem_total_kb=$(awk '/MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
    mem_avail_kb=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
    mem_total=$((mem_total_kb / 1024))
    mem_avail=$((mem_avail_kb / 1024))
    mem_used=$((mem_total - mem_avail))
    mem_pct=$(( mem_total > 0 ? mem_used * 100 / mem_total : 0 ))

    # CPU
    cpu_cores=$(nproc 2>/dev/null || echo 0)
    cpu_model=$(awk -F': ' '/^model name/ {print $2; exit}' /proc/cpuinfo 2>/dev/null | head -1 || echo "Unknown")
    load_avg=$(awk '{printf "%.2f", $1}' /proc/loadavg 2>/dev/null || echo "0.00")

    # Disk
    read -r disk_total disk_used disk_avail disk_pct_str <<< "$(df -BG / 2>/dev/null | awk 'NR==2 {print $2,$3,$4,$5}' || echo "0G 0G 0G 0%")"
    disk_pct=${disk_pct_str//[^0-9]/}

    # Network & system
    internal_ip=$(ip -4 route get 8.8.8.8 2>/dev/null | awk '{print $7; exit}' || echo "127.0.0.1")
    container_id=$(hostname 2>/dev/null | cut -c1-12 || echo "Unknown")
    uptime=$(uptime -p 2>/dev/null | sed 's/^up //g' || echo "Unknown")
    kernel=$(uname -r 2>/dev/null || echo "Unknown")

    # Java
    if command -v java >/dev/null 2>&1; then
        java_version=$(java -version 2>&1 | awk -F '"' '/version/ {print $2}')
        java_vendor=$(java -version 2>&1 | head -n1 | xargs)
    else
        java_version="N/A"
        java_vendor="N/A"
    fi

    cat <<EOF
Memory:  Used: $mem_used MB / Total: $mem_total MB  (${mem_pct}%)
CPU:     Cores: $cpu_cores, Model: $cpu_model, Load Avg: $load_avg
Disk:    Used: $disk_used / Total: $disk_total (${disk_pct}%)
Network: IP: $internal_ip
System:  Container ID: $container_id, Uptime: $uptime, Kernel: $kernel
Java:    Version: $java_version, Vendor: $java_vendor
EOF
}

# Validate environment
validate_environment() {
    local status=0
    # Disk check
    disk_pct=$(df / 2>/dev/null | awk 'NR==2 {print $5}' | tr -d '% ')
    (( disk_pct > 90 )) && { log "ERROR" "Disk usage critical: ${disk_pct}%"; status=1; }
    (( disk_pct > 80 && disk_pct <= 90 )) && log "WARNING" "High disk usage: ${disk_pct}%"

    # Memory check
    mem_total_kb=$(awk '/MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
    mem_avail_kb=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
    mem_used=$(( (mem_total_kb - mem_avail_kb) * 100 / mem_total_kb ))
    (( mem_used > 90 )) && { log "ERROR" "Memory usage critical: ${mem_used}%"; status=1; }
    (( mem_used > 80 && mem_used <= 90 )) && log "WARNING" "High memory usage: ${mem_used}%"
    return $status
}

# =================== STARTUP SEQUENCE ===================

if $IS_TTY; then
    clear
    # Top double border
    echo -e "\033[1;32m╔════════════════════════════════════════════════════════════════════════╗\033[0m"
    echo -e "\033[1;32m║ ⚡⚡⚡ ENTERPRISE CONTAINER FRAMEWORK v4.3.0 ⚡⚡⚡                        ║\033[0m"
    echo -e "\033[1;32m╠════════════════════════════════════════════════════════════════════════╣\033[0m"

    # Dynamic system info
    echo -e "\033[1;36m║ User: $(whoami)\033[0m\033[1;33m | Host: $(hostname)\033[0m\033[1;36m | Date: $(date +'%Y-%m-%d %H:%M:%S')\033[0m\033[1;36m                        ║\033[0m"
    echo -e "\033[1;36m║ Container ID: $(hostname | cut -c1-12)\033[0m\033[1;33m | Kernel: $(uname -r)\033[0m\033[1;36m | Uptime: $(uptime -p)\033[0m\033[1;36m                  ║\033[0m"
    
    # Optional system stats placeholders
    echo -e "\033[1;35m║ Memory: 0 MB / 0 MB  | CPU: 0% | Disk: 0% | Network: 0.0.0.0                        ║\033[0m"
    
    # Middle separator
    echo -e "\033[1;32m╠════════════════════════════════════════════════════════════════════════╣\033[0m"

    # Motivational message / extra info
    echo -e "\033[1;33m║ 🚀 Container is booting up. Prepare for a lightning-fast startup! ⚡         ║\033[0m"
    echo -e "\033[1;33m║ 🔧 Logs redirected to /tmp/container_startup.log                               ║\033[0m"
    
    # Bottom border
    echo -e "\033[1;32m╚════════════════════════════════════════════════════════════════════════╝\033[0m"
    echo ""
fi

loading_indicator "Initializing Enterprise Container Framework..." 3

log "INFO" "Collecting system diagnostics..."
SYSTEM_INFO=$(get_system_diagnostics)

log "INFO" "Validating container environment..."
validate_environment
(( $? != 0 )) && { log "ERROR" "Environment validation failed"; exit 1; }

log "INFO" "System Information:"
echo "$SYSTEM_INFO"

log "INFO" "System Health Metrics:"
echo "$(progress_bar $mem_used) Memory Usage"
echo "$(progress_bar $disk_pct) Disk Usage"

log "INFO" "Executing startup command..."
log "INFO" "Startup command: $STARTUP"
log "INFO" "Working directory: $(pwd)"

STARTUP_LOG="/tmp/container_startup.log"
log "INFO" "Redirecting output to $STARTUP_LOG"

# Run server
eval "$STARTUP" &> "$STARTUP_LOG"

if $IS_TTY; then
    log "INFO" "Tailing startup log..."
    tail -f "$STARTUP_LOG"
else
    log "INFO" "Startup process running in background. Check $STARTUP_LOG for output."
fi

exit 0
