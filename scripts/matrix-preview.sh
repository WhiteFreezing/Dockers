#!/usr/bin/env bash
# Print the full (vendor, version, base image) matrix that CI will fan out.
# Useful when adding a vendor / version to versions.json to verify the result
# before pushing.
#
# Usage: ./scripts/matrix-preview.sh

set -euo pipefail

if ! command -v jq >/dev/null; then
  echo "jq is required" >&2
  exit 1
fi

cd "$(dirname "$0")/.."

printf '%-12s  %-4s  %s\n' VENDOR VER 'BASE IMAGE'
printf '%-12s  %-4s  %s\n' '----' '---' '----------'

jq -r '
  .vendors | to_entries[] as $v
  | $v.value.versions[]
  | "\($v.key)\t\(.)\t\($v.value.image | gsub("\\{version\\}"; .))"
' versions.json | awk -F'\t' '{printf "%-12s  %-4s  %s\n", $1, $2, $3}'

TOTAL=$(jq -r '[.vendors[].versions | length] | add' versions.json)
ARCHES=$(jq -r '.platforms | length' versions.json)
echo
echo "Total: ${TOTAL} images × ${ARCHES} arches = $((TOTAL * ARCHES)) CI build jobs"
