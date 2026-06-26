#!/usr/bin/env bash
# Print Aikar's recommended JVM flags for the given heap size.
# Source: https://docs.papermc.io/paper/aikars-flags
#
# Usage:
#   ./scripts/aikar-flags.sh <MEMORY_MB> [jar_path]
#
# Example:
#   ./scripts/aikar-flags.sh 4096 server.jar
#   ./scripts/aikar-flags.sh 12288         # 12 GB heap, no jar
#
# Heap-size-dependent tuning kicks in at ≥12 GB (-XX:G1NewSizePercent goes 40
# instead of 30, G1MaxNewSizePercent 50 instead of 40, etc).

set -euo pipefail

MEM_MB="${1:-4096}"
JAR="${2:-server.jar}"

if ! [[ "${MEM_MB}" =~ ^[0-9]+$ ]]; then
  echo "error: memory must be a positive integer (MB)" >&2
  exit 1
fi

if [ "${MEM_MB}" -ge 12288 ]; then
  G1_NEW_SIZE=40
  G1_MAX_NEW_SIZE=50
  G1_HEAP_REGION=16M
  G1_RESERVE=15
  IHOP=20
else
  G1_NEW_SIZE=30
  G1_MAX_NEW_SIZE=40
  G1_HEAP_REGION=8M
  G1_RESERVE=20
  IHOP=15
fi

cat <<EOF
java -Xms${MEM_MB}M -Xmx${MEM_MB}M \\
  -XX:+UseG1GC \\
  -XX:+ParallelRefProcEnabled \\
  -XX:MaxGCPauseMillis=200 \\
  -XX:+UnlockExperimentalVMOptions \\
  -XX:+DisableExplicitGC \\
  -XX:+AlwaysPreTouch \\
  -XX:G1NewSizePercent=${G1_NEW_SIZE} \\
  -XX:G1MaxNewSizePercent=${G1_MAX_NEW_SIZE} \\
  -XX:G1HeapRegionSize=${G1_HEAP_REGION} \\
  -XX:G1ReservePercent=${G1_RESERVE} \\
  -XX:G1HeapWastePercent=5 \\
  -XX:G1MixedGCCountTarget=4 \\
  -XX:InitiatingHeapOccupancyPercent=${IHOP} \\
  -XX:G1MixedGCLiveThresholdPercent=90 \\
  -XX:G1RSetUpdatingPauseTimePercent=5 \\
  -XX:SurvivorRatio=32 \\
  -XX:+PerfDisableSharedMem \\
  -XX:MaxTenuringThreshold=1 \\
  -Dusing.aikars.flags=https://mcflags.emc.gs \\
  -Daikars.new.flags=true \\
  -jar ${JAR} nogui
EOF
