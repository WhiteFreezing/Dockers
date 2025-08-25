#!/bin/bash
set -euo pipefail

readonly SCRIPT_VERSION="2.2.0"
readonly LOG_FILE="/home/container/container-startup.log"  # writable path
readonly MAX_LOG_SIZE=$((10 * 1024 * 1024)) # 10MB

declare -A COLORS=(
  ["RESET"]='\033[0m' ["BOLD"]='\033[1m' ["DIM"]='\033[2m'
  ["RED"]='\033[0;31m' ["GREEN"]='\033[0;32m' ["YELLOW"]='\033[1;33m'
  ["BLUE"]='\033[0;34m' ["MAGENTA"]='\033[0;35m' ["CYAN"]='\033[0;36m'
  ["WHITE"]='\033[1;37m' ["GRAY"]='\033[0;90m'
  ["BG_RED"]='\033[41m' ["BG_GREEN"]='\033[42m' ["BG_YELLOW"]='\033[43m'
)

declare -A SYSTEM_INFO JAVA_INFO NETWORK_INFO CONTAINER_INFO
declare -a STARTUP_WARNINGS=() STARTUP_ERRORS=()
declare STARTUP_COMMAND=""
declare IS_TTY=false
declare VERBOSE_MODE=false

# Logging with buffer and safe fallback
LOG_BUFFER=""
log_to_buffer() {
  LOG_BUFFER+="\$1\n"
}

flush_log_buffer() {
  if [[ -n "$LOG_BUFFER" ]]; then
    if ! echo -e "$LOG_BUFFER" >> "$LOG_FILE" 2>/dev/null; then
      echo -e "$LOG_BUFFER"
    fi
    LOG_BUFFER=""
  fi
}

setup_logging() {
  local log_dir
  log_dir=$(dirname "$LOG_FILE")
  [[ ! -d "$log_dir" ]] && mkdir -p "$log_dir" 2>/dev/null || true

  if [[ -f "$LOG_FILE" ]]; then
    local log_size
    log_size=$(stat -c%s "$LOG_FILE" 2>/dev/null || echo 0)
    [[ $log_size -gt $MAX_LOG_SIZE ]] && mv "$LOG_FILE" "${LOG_FILE}.old" 2>/dev/null || true
  fi

  {
    echo "============================================================="
    echo " Container Startup Log - $(date)"
    echo " Script Version: $SCRIPT_VERSION"
    echo "============================================================="
  } >> "$LOG_FILE" 2>/dev/null || true
}

check_tty() {
  [[ -t 1 ]] && { IS_TTY=true; VERBOSE_MODE=true; }
}

spinner() {
  local pid=\$1
  local message=\$2
  local delay=0.1
  local spin_chars='|/-\'

  if [[ "$IS_TTY" != true || "$VERBOSE_MODE" != true ]]; then
    echo -n "[$message] "
    wait "$pid" 2>/dev/null
    return $?
  fi

  local i=0
  while kill -0 "$pid" 2>/dev/null; do
    printf "\r [%c] %s" "${spin_chars:$((i%4)):1}" "$message"
    ((i++))
    sleep "$delay"
  done

  wait "$pid"
  local status=$?
  printf "\r"

  if [[ $status -eq 0 ]]; then
    echo -e "${COLORS[GREEN]}✓${COLORS[RESET]} [$message] - Completed successfully"
  else
    echo -e "${COLORS[RED]}✗${COLORS[RESET]} [$message] - Failed with exit code $status"
  fi

  return $status
}

progress_bar() {
  local progress=\$1
  local width=${2:-40}
  [[ "$IS_TTY" != true ]] && { echo -n "[${progress}%] "; return; }
  local filled=$((progress * width / 100))
  local empty=$((width - filled))
  printf "["
  [[ $filled -gt 0 ]] && printf "%${filled}s" | tr ' ' '█'
  [[ $empty -gt 0 ]] && printf "%${empty}s" | tr ' ' '░'
  printf "] %d%%" "$progress"
}

log_message() {
  local level=\$1
  local message=\$2
  local timestamp
  timestamp=$(date +"%Y-%m-%d %H:%M:%S")
  local color="${COLORS[$level]:-}"
  local log_entry="[$timestamp] [$level] $message"

  if [[ "$IS_TTY" == true ]]; then
    echo -e "${color}${log_entry}${COLORS[RESET]}"
  else
    echo "$log_entry"
  fi

  log_to_buffer "$log_entry"
}

# --- Safe system info ---
get_system_info() {
  log_message "DEBUG" "Starting get_system_info"

  if [[ ! -f /proc/meminfo ]]; then
    log_message "ERROR" "/proc/meminfo not found"
    return 1
  fi

  local mem_info
  mem_info=$(awk '/^MemTotal:|^MemAvailable:/ {print \$2}' /proc/meminfo ) # Odstránené &>/dev/null
  if [[ -n "$mem_info" ]]; then
    local mem_values=($mem_info)
    SYSTEM_INFO[mem_total]=$(( ${mem_values[0]:-0}/1024 ))
    SYSTEM_INFO[mem_avail]=$(( ${mem_values[1]:-0}/1024 ))
    SYSTEM_INFO[mem_used]=$(( SYSTEM_INFO[mem_total] - SYSTEM_INFO[mem_avail] ))
    SYSTEM_INFO[mem_pct]=$(( SYSTEM_INFO[mem_total] > 0 ? SYSTEM_INFO[mem_used] * 100 / SYSTEM_INFO[mem_total] : 0 ))
  fi

  SYSTEM_INFO[cpu_cores]=$(nproc ) # Odstránené &>/dev/null
  log_message "DEBUG" "nproc returned: ${SYSTEM_INFO[cpu_cores]}"
  SYSTEM_INFO[cpu_model]=$(awk -F': ' '/^model name/ {print \$2; exit}' /proc/cpuinfo ) # Odstránené &>/dev/null
  log_message "DEBUG" "cpu_model awk returned: ${SYSTEM_INFO[cpu_model]}"
  SYSTEM_INFO[load_avg]=$(cut -d' ' -f1 /proc/loadavg ) # Odstránené &>/dev/null
    log_message "DEBUG" "load_avg cut returned: ${SYSTEM_INFO[load_avg]}"

  local disk_info
  disk_info=$(df -k /  | awk 'NR==2 {print \$2, \$3, \$4, \$5}') # Odstránené &>/dev/null
  if [[ $? -ne 0 ]]; then
    log_message "ERROR" "df -k / failed"
    return 1
  fi
  if [[ -n "$disk_info" ]]; then
    local disk_values=($disk_info)
    SYSTEM_INFO[disk_total]=${disk_values[0]:-0}
    SYSTEM_INFO[disk_used]=${disk_values[1]:-0}
    SYSTEM_INFO[disk_avail]=${disk_values[2]:-0}
    SYSTEM_INFO[disk_pct]=${disk_values[3]%?}
  fi

  SYSTEM_INFO[uptime]=$(uptime -p  | sed 's/up //' || echo "Unknown") # Odstránené &>/dev/null
  log_message "DEBUG" "uptime returned: ${SYSTEM_INFO[uptime]}"
  SYSTEM_INFO[kernel]=$(uname -r ) # Odstránené &>/dev/null
  log_message "DEBUG" "uname -r returned: ${SYSTEM_INFO[kernel]}"
  log_message "DEBUG" "Finished get_system_info"
}

# --- Safe Java info ---
get_java_info() {
  log_message "DEBUG" "Starting get_java_info"
  local java_cmd
  java_cmd=$(command -v java 2>/dev/null || true)

  if [[ -n "$java_cmd" ]]; then
    local java_version_output
    java_version_output=$(java -version 2>&1 | head -n3)
    JAVA_INFO[version]=$(echo "$java_version_output" | head -n1 | grep -o '"[^"]*"' | tr -d '"' || echo "Unknown")
    JAVA_INFO[vendor]=$(echo "$java_version_output" | grep -iE "openjdk|oracle|azul|amazon" | head -n1 || echo "Unknown")
    JAVA_INFO[home]=$(dirname $(dirname $(readlink -f "$java_cmd" 2>/dev/null)) 2>/dev/null || echo "Unknown")

    if [[ "${JAVA_INFO[version]}" =~ ^1\.[6-8]\. ]]; then
      STARTUP_WARNINGS+=("Java version ${JAVA_INFO[version]} is outdated")
    fi
  else
    JAVA_INFO[version]="Not installed"
    JAVA_INFO[vendor]="N/A"
    JAVA_INFO[home]="N/A"
    STARTUP_ERRORS+=("Java is not installed")
  fi
  log_message "DEBUG" "Finished get_java_info"
}

# --- Safe network info ---
get_network_info() {
  log_message "DEBUG" "Starting get_network_info"
  NETWORK_INFO[hostname]=$(hostname 2>/dev/null || echo "Unknown")

  NETWORK_INFO[internal_ip]="Unknown"
  if command -v ip >/dev/null 2>&1; then
    NETWORK_INFO[internal_ip]=$(ip route get 1.1.1.1 2>/dev/null | awk '{print \$7; exit}' || echo "Unknown")
  fi

  NETWORK_INFO[external_ip]="Unknown"
  if command -v curl >/dev/null 2>&1 && command -v timeout >/dev/null 2>&1; then
    NETWORK_INFO[external_ip]=$(timeout 3 curl -s --max-time 2 ifconfig.me 2>/dev/null || echo "Unknown")
  fi

  local interfaces="None"
  if command -v ip >/dev/null 2>&1; then
    interfaces=$(ip -br addr show 2>/dev/null | awk '$2=="UP" && \$3!~/^127/ {printf "%s(%s) ", \$1, \$3}' || echo "None")
  fi
  NETWORK_INFO[interfaces]=${interfaces% }
  log_message "DEBUG" "Finished get_network_info"
}

# --- Container info ---
get_container_info() {
  log_message "DEBUG" "Starting get_container_info"
  if [[ -f /.dockerenv || -f /.dockerinit ]]; then
    CONTAINER_INFO[type]="Docker"
    CONTAINER_INFO[id]=$(awk -F'/' '/docker/ {print substr($NF,1,12); exit}' /proc/self/cgroup 2>/dev/null || echo "Unknown")
  elif [[ -f /run/.containerenv ]]; then
    CONTAINER_INFO[type]="Podman"
    CONTAINER_INFO[id]=$(hostname 2>/dev/null || echo "Unknown")
  else
    CONTAINER_INFO[type]="None"
    CONTAINER_INFO[id]="N/A"
  fi

  CONTAINER_INFO[name]=$(hostname 2>/dev/null || echo "Unknown")
  log_message "DEBUG" "Finished get_container_info"
}

collect_all_info() {
  get_system_info &
  local sys_pid=$!
  log_message "DEBUG" "sys_pid: $sys_pid"
  [[ -z "$sys_pid" || "$sys_pid" -eq 0 ]] && log_message "ERROR" "Failed to start get_system_info"

  get_java_info &
  local java_pid=$!
   log_message "DEBUG" "java_pid: $java_pid"
  [[ -z "$java_pid" || "$java_pid" -eq 0 ]] && log_message "ERROR" "Failed to start get_java_info"

  get_network_info &
  local net_pid=$!
   log_message "DEBUG" "net_pid: $net_pid"
  [[ -z "$net_pid" || "$net_pid" -eq 0 ]] && log_message "ERROR" "Failed to start get_network_info"

  get_container_info &
  local cont_pid=$!
   log_message "DEBUG" "cont_pid: $cont_pid"
  [[ -z "$cont_pid" || "$cont_pid" -eq 0 ]] && log_message "ERROR" "Failed to start get_container_info"

  [[ -n "$sys_pid" ]] && spinner "$sys_pid" "Gathering system information" || log_message "WARNING" "Skipping system info spinner"
  [[ -n "$java_pid" ]] && spinner "$java_pid" "Checking Java runtime" || log_message "WARNING" "Skipping java info spinner"
  [[ -n "$net_pid" ]] && spinner "$net_pid" "Collecting network information" || log_message "WARNING" "Skipping network info spinner"
  [[ -n "$cont_pid" ]] && spinner "$cont_pid" "Detecting container environment" || log_message "WARNING" "Skipping container info spinner"
}

main() {
  setup_logging
  check_tty

  log_message "INFO" "Starting container initialization (v$SCRIPT_VERSION)"
  collect_all_info
  flush_log_buffer

  STARTUP_COMMAND="${STARTUP:-}"
  if [[ -z "$STARTUP_COMMAND" ]]; then
    log_message "ERROR" "No startup command specified"
    exit 1
  fi

  [[ ${#STARTUP_ERRORS[@]} -gt 0 ]] && {
    log_message "ERROR" "Critical errors detected, aborting startup"
    exit 1
  }

  log_message "INFO" "Launching application: $STARTUP_COMMAND"
  exec $STARTUP_COMMAND
}

trap 'echo -e "\n${COLORS[YELLOW]}Received signal, shutting down...${COLORS[RESET]}"; flush_log_buffer; exit 130' INT TERM

main "$@"