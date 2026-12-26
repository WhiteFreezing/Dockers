#!/usr/bin/env bash
# Download the latest (or pinned) Paper build for a Minecraft version.
# Usage: ./scripts/download-paper.sh <minecraft_version|latest> [build_number]

set -euo pipefail

API="https://fill.papermc.io/v3/projects/paper"
UA="WhiteFreezing-Dockers (https://github.com/WhiteFreezing/Dockers)"
MC="${1:?usage: $0 <minecraft_version|latest> [build_number]}"
BUILD="${2:-latest}"

if [ "${MC}" = "latest" ]; then
  MC=$(curl -fsSL -A "${UA}" "${API}" | jq -r '[.versions[][] | select(test("-(pre|rc|SNAPSHOT)") | not)][0]')
  echo "[paper] resolved 'latest' MC → ${MC}" >&2
fi

if [ "${BUILD}" = "latest" ]; then
  DATA=$(curl -fsSL -A "${UA}" "${API}/versions/${MC}/builds" | jq '([.[] | select(.channel == "STABLE")] + .)[0]')
else
  DATA=$(curl -fsSL -A "${UA}" "${API}/versions/${MC}/builds/${BUILD}")
fi

JAR=$(echo "${DATA}" | jq -r '.downloads["server:default"].name')
URL=$(echo "${DATA}" | jq -r '.downloads["server:default"].url')
SHA=$(echo "${DATA}" | jq -r '.downloads["server:default"].checksums.sha256')

echo "[paper] downloading ${JAR} ($(echo "${DATA}" | jq -r '.channel'))" >&2
curl -fSL --progress-bar -A "${UA}" -o "${JAR}" "${URL}"
echo "${SHA}  ${JAR}" | sha256sum -c - >&2
echo "[paper] saved to $(pwd)/${JAR}" >&2

echo "${JAR}"
