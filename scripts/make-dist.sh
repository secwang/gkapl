#!/bin/sh
# Build a self-contained per-platform tarball: bin/gkapl + libexec/gkapl + gk.
set -eu

ROOT=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
OUTDIR=${1:-"$ROOT/dist"}
VERSION=$(sed -n '1p' "$ROOT/VERSION" 2>/dev/null || echo unknown)
OS=$(uname -s | tr 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' 'abcdefghijklmnopqrstuvwxyz')
ARCH=$(uname -m)
NAME="gkapl-${VERSION}-${OS}-${ARCH}"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/gkapl-dist.XXXXXX")
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT HUP INT TERM

STAGE="$TMP/$NAME"
mkdir -p "$STAGE" "$OUTDIR"
cd "$ROOT"

make install PREFIX=/ DESTDIR="$STAGE" \
  BUNDLE_GK="${BUNDLE_GK:-1}" \
  GK_BIN="${GK_BIN:-../gk/gk}" \
  GK_VERSION="${GK_VERSION:-}" \
  GK_SHA256="${GK_SHA256:-}" \
  GK_TARBALL="${GK_TARBALL:-}" \
  GK_URL="${GK_URL:-}" \
  GK_CACHE="${GK_CACHE:-}" >&2

cp README.md LICENSE "$STAGE/"
tar -czf "$OUTDIR/$NAME.tar.gz" -C "$TMP" "$NAME"
printf '%s\n' "$OUTDIR/$NAME.tar.gz"
