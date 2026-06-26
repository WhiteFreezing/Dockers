#!/usr/bin/env bash
# Download the latest (or pinned) Paper build for a given Minecraft version.
#
# Usage:
#   ./scripts/download-paper.sh <minecraft_version> [build_number]
#
# Examples:
#   ./scripts/download-paper.sh 1.21.3              # latest stable build
#   ./scripts/download-paper.sh 1.21.3 200          # pin specific build
#   ./scripts/download-paper.sh latest              # newest Minecraft + newest build
#
# Output: writes the jar to ./paper-<mc>-<build>.jar in the current directory
# and prints the path to stdout.

set -euo pipefail

API="https://api.papermc.io/v2"
MC="${1:?usage: $0 <minecraft_version|latest> [build_number]}"
BUILD="${2:-latest}"

if [ "${MC}" = "latest" ]; then
  MC=$(curl -fsSL "${API}/projects/paper" | jq -r '.versions[-1]')
  echo "[paper] resolved 'latest' MC → ${MC}" >&2
fi

if [ "${BUILD}" = "latest" ]; then
  # Prefer the default channel (stable), fall back to experimental.
  BUILDS_JSON=$(curl -fsSL "${API}/projects/paper/versions/${MC}/builds")
  BUILD=$(echo "${BUILDS_JSON}" | jq -r '[.builds[] | select(.channel == "default") | .build] | last // empty')
  if [ -z "${BUILD}" ] || [ "${BUILD}" = "null" ]; then
    BUILD=$(echo "${BUILDS_JSON}" | jq -r '.builds[-1].build')
    echo "[paper] no stable build for ${MC}, using experimental ${BUILD}" >&2
  fi
fi

JAR="paper-${MC}-${BUILD}.jar"
URL="${API}/projects/paper/versions/${MC}/builds/${BUILD}/downloads/${JAR}"

echo "[paper] downloading ${JAR}" >&2
curl -fSL --progress-bar -o "${JAR}" "${URL}"
echo "[paper] saved to $(pwd)/${JAR}" >&2

echo "${JAR}"
