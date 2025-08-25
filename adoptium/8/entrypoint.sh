#!/bin/bash
set -euo pipefail

cd /home/container || { echo -e "\033[0;91m❌\033[0m Failed to change directory to /home/container"; exit 1; }

# ============================================================================
# ENTERPRISE CONTAINER INITIALIZATION FRAMEWORK
# ============================================================================
# Version 4.2.0 | Optimized for production environments
# ============================================================================

# Terminal detection
IS_TTY=false
[[ -t 1 ]] && IS_TTY=true

# ============================================================================
# COLORS AND ICONS
# ============================================================================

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

declare -A ICONS=(
    [success]='✓'
    [warning]='⚠'
    [error]='✗'
    [info]='ℹ'
    [container]='⬢'
    [server]='⚡'
    [cpu]='⚙'
    [memory]='⛁'
    [disk]='⛃'
    [network]='🌐'
    [java]='☕'
    [clock]='⏱'
    [check]='✔'
    [spinner]='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    [progress_fill]='█'
    [progress_empty]='░'
)

# Color helper
colorize() {
    local style=$1
    local text=$2
    if $IS_TTY; then
        echo -ne "${COLORS[$style]}${text}${COLORS[reset]}"
    else
        echo -n "$text"
    fi
}

# ============================================================================
# LOGGING
# ============================================================================

log() {
    local level=$1
    local message=$2
    local timestamp
    timestamp=$(date +"%Y-%m-%d %H:%M:%S")

    local icon color
    case $level in
        INFO)    icon="${ICONS[info]}"; color="info" ;;
        SUCCESS) icon="${ICONS[success]}"; color="success" ;;
        WARNING) icon="${ICONS[warning]}"; color="warning" ;;
        ERROR)   icon="${ICONS[error]}"; color="danger" ;;
        *)       icon=""; color="text" ;;
    esac

    if $IS_TTY; then
        echo -e "$(colorize $color "$icon") $(colorize dim "[$timestamp]") $(colorize $color "$message")"
    else
        echo "[$timestamp] [$level] $message"
    fi
}

# ============================================================================
# LOADING INDICATOR
# ============================================================================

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

# ============================================================================
# PROGRESS BAR
# ============================================================================

progress_bar() {
    local value=$1
    local max=${2:-100}
    local width=28
    local filled=$((value * width / max))
    local empty=$((width - filled))

    (( value > max )) && value=$max
    (( filled > width )) && filled=$width

    local color
    if (( value < 75 )); then
        color="success"
    elif (( value < 90 )); then
        color="warning"
    else
        color="danger"
    fi

    local bar="["
    (( filled > 0 )) && bar+=$(printf "%${filled}s" | tr ' ' "${ICONS[progress_fill]}")
    (( empty > 0 )) && bar+=$(printf "%${empty}s" | tr ' ' "${ICONS[progress_empty]}")
    bar+="] $(colorize $color "%3d%%" $value)"

    echo "$bar"
}

# ============================================================================
# SYSTEM DIAGNOSTICS
# ============================================================================

get_system_diagnostics() {
    local mem_total mem_avail mem_used mem_pct
    mem_total=$(awk '/MemTotal:/ {printf "%.1f", $2/1048576}' /proc/meminfo 2>/dev/null || echo 0)
    mem_avail=$(awk '/MemAvailable:/ {printf "%.1f", $2/1048576}' /proc/meminfo 2>/dev/null || echo 0)
    mem_used=$(printf "%.1f" $(bc -l <<< "$mem_total - $mem_avail") 2>/dev/null || echo 0)
    mem_pct=$(printf "%d" $(bc -l <<< "($mem_used / $mem_total) * 100") 2>/dev/null || echo 0)

    local cpu_cores cpu_model load_avg
    cpu_cores=$(nproc 2>/dev/null || echo 0)
    cpu_model=$(awk -F': ' '/^model name/ {print $2; exit}' /proc/cpuinfo 2>/dev/null | cut -c1-35 || echo "Unknown")
    load_avg=$(awk '{printf "%.2f", $1}' /proc/loadavg 2>/dev/null || echo "0.00")

    local disk_total disk_used disk_avail disk_pct
    read -r disk_total disk_used disk_avail disk_pct_str <<< "$(df -BG / 2>/dev/null | awk 'NR==2 {print $2,$3,$4,$5}' || echo "0G 0G 0G 0%")"
    disk_pct=${disk_pct_str//[^0-9]/}

    local internal_ip container_id uptime kernel
    internal_ip=$(ip -4 route get 8.8.8.8 2>/dev/null | awk '{print $7; exit}' || hostname -i || echo "127.0.0.1")
    container_id=$(hostname 2>/dev/null | cut -c1-12 || echo "Unknown")
    uptime=$(uptime -p 2>/dev/null | sed 's/^up //g' || echo "Unknown")
    kernel=$(uname -r 2>/dev/null || echo "Unknown")

    local java_version java_vendor
    if command -v java >/dev/null 2>&1; then
        java_version=$(java -version 2>&1 | grep "version" | awk '{print $3}' | tr -d '"')
        java_vendor=$(java -version 2>&1 | grep -i "vendor" | awk -F': ' '{print $2}')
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

# ============================================================================
# ENVIRONMENT VALIDATION
# ============================================================================

validate_environment() {
    local status=0

    [[ ! -d "/home/container" ]] && { log "ERROR" "Missing /home/container"; status=1; }
    [[ ! -d "/tmp" ]] && { log "ERROR" "Missing /tmp"; status=1; }

    local disk_pct mem_pct
    disk_pct=$(df / 2>/dev/null | awk 'NR==2 {print $5}' | tr -d '% ')
    mem_pct=$(awk '/MemAvailable:/ {printf "%.0f", 100 * $3 / $2}' /proc/meminfo 2>/dev/null || echo 0)

    (( disk_pct > 90 )) && log "ERROR" "Disk usage critical: ${disk_pct}%" && status=1
    (( disk_pct > 80 && disk_pct <= 90 )) && log "WARNING" "Disk usage high: ${disk_pct}%"

    (( mem_pct > 90 )) && log "ERROR" "Memory usage critical: ${mem_pct}%" && status=1
    (( mem_pct > 80 && mem_pct <= 90 )) && log "WARNING" "Memory usage high: ${mem_pct}%"

    return $status
}

# ============================================================================
# STARTUP SEQUENCE
# ============================================================================

# Header
if $IS_TTY; then
    clear
    HEADER=$(cat <<'EOF'
 ██████╗  ██████╗ ██╗      ██╗   ██╗
██╔═══██╗██╔═══██╗██║      ██║   ██║
██║   ██║██║   ██║██║      ██║   ██║
██║   ██║██║   ██║██║      ██║   ██║
╚██████╔╝╚██████╔╝███████╗╚██████╔╝
 ╚═════╝  ╚═════╝ ╚══════╝ ╚═════╝
EOF
)
    colorize bold "$HEADER"
    echo ""
fi

loading_indicator "Initializing Enterprise Container Framework..." 3

# Diagnostics
log "INFO" "Collecting system diagnostics..."
SYSTEM_INFO=$(get_system_diagnostics)

# Validation
log "INFO" "Validating container environment..."
validate_environment
VALIDATION_STATUS=$?
[[ $VALIDATION_STATUS -ne 0 ]] && log "ERROR" "Environment validation failed." && exit 1

# Display diagnostics
log "INFO" "System Information:"
echo "$SYSTEM_INFO"

# Health metrics
log "INFO" "System Health Metrics:"
mem_pct=$(awk '/MemAvailable:/ {printf "%.0f", 100 * $3 / $2}' /proc/meminfo 2>/dev/null || echo 0)
disk_pct=$(df / 2>/dev/null | awk 'NR==2 {print $5}' | tr -d '% ')
echo "$(progress_bar $mem_pct 100) Memory Usage"
echo "$(progress_bar $disk_pct 100) Disk Usage"

# Execute startup
log "INFO" "Executing startup command..."
log "INFO" "Startup command: $STARTUP"
log "INFO" "Working directory: $(pwd)"
STARTUP_LOG="/tmp/container_startup.log"
log "INFO" "Redirecting startup output to $STARTUP_LOG"

eval "$STARTUP" &> "$STARTUP_LOG"

if $IS_TTY; then
    log "INFO" "Tailing startup log..."
    tail -f "$STARTUP_LOG"
else
    log "INFO" "Startup running in background. Check $STARTUP_LOG"
fi

exit 0
