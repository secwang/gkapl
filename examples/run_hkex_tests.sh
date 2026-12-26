#!/bin/sh
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"
TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT
cat examples/hkex_matching.gkapl examples/hkex_matching_cases.gkapl > "$TMP"
OUT=$(bin/gkapl "$TMP" 2>&1 || true)
printf '%s\n' "$OUT"
printf '%s\n' "$OUT" | grep -q 'PASS hkex matching engine'
if printf '%s\n' "$OUT" | grep -Eq 'ERROR|assertion failure'; then exit 1; fi
