#!/bin/sh
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"
OUT=$(bin/gkapl examples/web_cases.gkapl 2>&1 || true)
printf '%s\n' "$OUT"
printf '%s\n' "$OUT" | grep -q 'PASS web http/https/websocket'
if printf '%s\n' "$OUT" | grep -Eq 'ERROR|assertion failure'; then exit 1; fi
