#!/bin/bash
set -euo pipefail
cd /home/container || { echo -e "\033[0;91m❌\033[0m Failed to change directory to /home/container"; exit 1; }

# ============================================================================
# ENTERPRISE CONTAINER INITIALIZATION FRAMEWORK
# ============================================================================
# Version 4.2.0 | Optimized for production environments
# Copyright © 2023 Enterprise Solutions Group | All Rights Reserved
# ============================================================================

# Terminal capabilities detection
IS_TTY=false
[[ -t 1 ]] && IS_TTY=true

# ============================================================================
# PROFESSIONAL VISUAL DESIGN SYSTEM
# ============================================================================

# Corporate color palette (ANSI 256-color for precision)
declare -A COLORS=(
    [primary]='\033[38;5;39m'    # Azure blue
    [secondary]='\033[38;5;33m'   # Deep ocean
    [accent]='\033[38;5;45m'     # Teal accent
    [success]='\033[38;5;42m'    # Emerald green
    [warning]='\033[38;5;214m'   # Amber
    [danger]='\033[38;5;202m'    # Coral red
    [info]='\033[38;5;38m'       # Sky blue
    [text]='\033[38;5;252m'      # Light gray
    [dim]='\033[2m'              # Dimmed text
    [bold]='\033[1m'
    [reset]='\033[0m'
)

# Unicode design elements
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

# Apply color styling with fallback for non-TTY
colorize() {
    local style=\$1
    local text=\$2

    if $IS_TTY; then
        echo -ne "${COLORS[$style]}${text}${COLORS[reset]}"
    else
        echo -n "$text"
    fi
}

# ============================================================================
# CORE UTILITY FUNCTIONS
# ============================================================================

# Professional logging with severity levels
log() {
    local level=\$1
    local message=\$2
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

# Advanced loading indicator with precise timing
loading_indicator() {
    local message="\$1"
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

# Professional progress bar with dynamic coloring
progress_bar() {
    local value=\$1
    local max=${2:-100}
    local width=28
    local filled=$((value * width / max))
    local empty=$((width - filled))

    # Clamp values
    (( value > max )) && value=$max
    (( filled > width )) && filled=$width

    # Determine color based on value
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

# Comprehensive system diagnostics
get_system_diagnostics() {
    # Memory metrics
    local mem_total mem_avail mem_used mem_pct
    if [[ -f /proc/meminfo ]]; then
        mem_total=$(awk '/MemTotal:/ {printf "%.1f", \$2/1048576}' /proc/meminfo 2>/dev/null || echo 0)
        mem_avail=$(awk '/MemAvailable:/ {printf "%.1f", \$2/1048576}' /proc/meminfo 2>/dev/null || echo 0)
        mem_used=$(printf "%.1f" $(bc -l <<< "$mem_total - $mem_avail") 2>/dev/null || echo 0)
        mem_pct=$(printf "%d" $(bc -l <<< "($mem_used / $mem_total) * 100" 2>/dev/null || echo 0) 2>/dev/null || echo 0)
    fi

    # CPU metrics
    local cpu_cores cpu_model load_avg
    cpu_cores=$(nproc 2>/dev/null || echo 0)
    cpu_model=$(awk -F': ' '/^model name/ {print \$2; exit}' /proc/cpuinfo 2>/dev/null | head -1 | sed 's/(R)//g; s/CPU//; s/  / /g' | cut -c1-35 || echo "Unknown")
    load_avg=$(awk '{printf "%.2f", \$1}' /proc/loadavg 2>/dev/null || echo "0.00")

    # Disk metrics
    local disk_total disk_used disk_avail disk_pct
    if command -v df >/dev/null 2>&1; then
        read -r disk_total disk_used disk_avail disk_pct_str <<< "$(df -BG / 2>/dev/null | awk 'NR==2 {print \$2,\$3,\$4,\$5}' || echo "0G 0G 0G 0%")"
        disk_pct=${disk_pct_str//[^0-9]/}
    fi

    # Network and system metrics
    local internal_ip container_id uptime kernel

    internal_ip=$(ip -4 route get 8.8.8.8 2>/dev/null | awk '{print \$7; exit}' | tr -d '\n' 2>/dev/null || hostname -i 2>/dev/null || echo "127.0.0.1")
    container_id=$(hostname 2>/dev/null | cut -c1-12 || echo "Unknown")
    uptime=$(uptime -p 2>/dev/null | sed 's/^up //g' || echo "Unknown")
    kernel=$(uname -r 2>/dev/null || echo "Unknown")

    # Java metrics (optional)
    local java_version java_vendor
    if command -v java >/dev/null 2>&1; then
        java_version=$((java -version 2>&1 | grep "version" | awk '{print \$3}' | tr -d '"') || echo "N/A")
        java_vendor=$((java -version 2>&1 | grep -i "Vendor" | awk -F': ' '{print \$2}' || echo "N/A"))
    else
        java_version="N/A"
        java_vendor="N/A"
    fi

    # Output in a structured format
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
# CONTAINER ENVIRONMENT VALIDATION
# ============================================================================

validate_environment() {
    local status=0

    # Check essential directories
    if [[ ! -d "/home/container" ]]; then
        log "ERROR" "Missing required directory: /home/container"
        status=1
    fi

    if [[ ! -d "/tmp" ]]; then
        log "ERROR" "Missing required directory: /tmp"
        status=1
    fi

    # Check disk space
    local disk_pct=$(df / 2>/dev/null | awk 'NR==2 {print \$5}' | tr -d '% ')
    if (( $(echo "$disk_pct > 90" | bc) )); then
        log "ERROR" "Critical disk space usage: ${disk_pct}%"
        status=1
    elif (( $(echo "$disk_pct > 80" | bc) )); then
        log "WARNING" "High disk space usage: ${disk_pct}%"
    fi

    # Check memory usage (example - tweak as needed)
    local mem_pct=$(awk '/MemAvailable:/ {printf "%.0f", 100 * \$3 / \$2}' /proc/meminfo 2>/dev/null || echo 0)
    if (( $(echo "$mem_pct > 90" | bc) )); then
        log "ERROR" "Critical memory usage: ${mem_pct}%"
        status=1
    elif (( $(echo "$mem_pct > 80" | bc) )); then
        log "WARNING" "High memory usage: ${mem_pct}%"
    fi

    return $status
}

# ============================================================================
# APPLICATION STARTUP SEQUENCE
# ============================================================================

# 1. Display Header
if $IS_TTY; then
    clear
    colorize bold "$(cat <<-'EOF'
     ██████╗  ██████╗ ██╗      ██╗   ██╗
    ██╔═══██╗██╔═══██╗██║      ██║   ██║
    ██║   ██║██║   ██║██║      ██║   ██║
    ██║   ██║██║   ██║██║      ██║   ██║
    ╚██████╔╝╚██████╔╝███████╗╚██████╔╝
     ╚═════╝  ╚═════╝ ╚══════╝ ╚═════╝
    EOF
    )"
    echo ""
fi

loading_indicator "Initializing Enterprise Container Framework..." 3

# 2. Gather System Information
log "INFO" "Collecting system diagnostics..."
SYSTEM_INFO=$(get_system_diagnostics)

# 3. Environment Validation
log "INFO" "Validating container environment..."
validate_environment
VALIDATION_STATUS=$?

if [[ $VALIDATION_STATUS -ne 0 ]]; then
    log "ERROR" "Container environment validation failed.  Aborting startup."
    exit 1
fi

# 4. Display System Information
log "INFO" "System Information:"
echo "$SYSTEM_INFO"

# 5. Display Health Metrics
log "INFO" "System Health Metrics:"
local mem_pct=$(awk '/MemAvailable:/ {printf "%.0f", 100 * \$3 / \$2}' /proc/meminfo 2>/dev/null || echo 0)
local disk_pct=$(df / 2>/dev/null | awk 'NR==2 {print \$5}' | tr -d '% ')
echo "$(progress_bar $mem_pct 100) Memory Usage"
echo "$(progress_bar $disk_pct 100) Disk Usage"

# 6. Execute Startup Command

log "INFO" "Executing startup command..."

# Display startup command and working directory
log "INFO" "Startup command: $STARTUP"
log "INFO" "Working directory: $(pwd)"

# Execute the startup command, redirecting output to a log file
# You might want to add a timestamp and container ID to the log file name
STARTUP_LOG="/tmp/container_startup.log"
log "INFO" "Redirecting startup output to $STARTUP_LOG"

# shellcheck disable=SC2086
eval "$STARTUP" &> "$STARTUP_LOG"

# Optionally, tail the log in real-time (if TTY)
if $IS_TTY; then
    log "INFO" "Tailing startup log..."
    tail -f "$STARTUP_LOG"
else
    log "INFO" "Startup process running in background. Check $STARTUP_LOG for output."
fi

# (Optional) Monitor the process and report if it exits unexpectedly

exit 0