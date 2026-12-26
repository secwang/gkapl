#!/bin/sh
# Fetch/build a pinned upstream gk source tarball and cache the resulting binary.
# Progress goes to stderr; the final resolved binary path is printed on stdout.
set -eu

ROOT=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
VERSION=${GK_VERSION:-}
if [ -z "$VERSION" ]; then
  VERSION=$(sed -n '1p' "$ROOT/GK_VERSION" 2>/dev/null || true)
fi
if [ -z "$VERSION" ]; then
  echo "gkapl: GK_VERSION is empty" >&2
  exit 1
fi

OS=$(uname -s | tr 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' 'abcdefghijklmnopqrstuvwxyz')
ARCH=$(uname -m)
CACHE=${GK_CACHE:-${XDG_CACHE_HOME:-${HOME}/.cache}/gkapl}
DIR="$CACHE/gk-${VERSION}-${OS}-${ARCH}"
BIN="$DIR/gk"

if [ -x "$BIN" ]; then
  printf '%s\n' "$BIN"
  exit 0
fi

SHA=${GK_SHA256:-}
if [ -z "$SHA" ] && [ -f "$ROOT/GK_SHA256" ]; then
  SHA=$(awk -v v="$VERSION" '$1 == v { print $2; exit }' "$ROOT/GK_SHA256")
fi

TARBALL=${GK_TARBALL:-}
URL=${GK_URL:-}
TMP=$(mktemp -d "${TMPDIR:-/tmp}/gkapl-gk.XXXXXX")
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT HUP INT TERM

fetch_url() {
  url=$1
  out=$2
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL -o "$out" "$url"
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$out" "$url"
  elif command -v ftp >/dev/null 2>&1; then
    ftp -o "$out" "$url" >/dev/null 2>&1
  else
    echo "gkapl: need curl, wget or ftp to download gk" >&2
    return 1
  fi
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{ print $1 }'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{ print $1 }'
  elif command -v sha256 >/dev/null 2>&1; then
    sha256 -q "$1"
  else
    echo "gkapl: cannot compute sha256 (need sha256sum, shasum or sha256)" >&2
    return 1
  fi
}

if [ -n "$TARBALL" ]; then
  if [ ! -f "$TARBALL" ]; then
    echo "gkapl: gk tarball not found: $TARBALL" >&2
    exit 1
  fi
  TGZ=$TARBALL
else
  if [ -z "$URL" ]; then
    URL="https://github.com/cmh25/gk/archive/${VERSION}.tar.gz"
  fi
  TGZ="$TMP/gk-source.tar.gz"
  echo "gkapl: downloading gk $VERSION from $URL" >&2
  fetch_url "$URL" "$TGZ"
fi

if [ -n "$SHA" ]; then
  GOT=$(sha256_of "$TGZ")
  if [ "$GOT" != "$SHA" ]; then
    echo "gkapl: gk sha256 mismatch for $VERSION" >&2
    echo "  expected $SHA" >&2
    echo "  got      $GOT" >&2
    exit 1
  fi
else
  echo "gkapl: no sha256 pinned for gk $VERSION; skipping checksum" >&2
fi

mkdir -p "$TMP/src"
tar -xzf "$TGZ" -C "$TMP/src" --strip-components=1

MAKE_BIN=${MAKE:-make}
echo "gkapl: building gk $VERSION (this takes a few seconds)" >&2
if ! (cd "$TMP/src" && "$MAKE_BIN") >"$TMP/build.log" 2>&1; then
  if [ "$MAKE_BIN" = make ] && command -v gmake >/dev/null 2>&1; then
    if ! (cd "$TMP/src" && gmake) >"$TMP/build.log" 2>&1; then
      tail -40 "$TMP/build.log" >&2
      echo "gkapl: gk build failed" >&2
      exit 1
    fi
  else
    tail -40 "$TMP/build.log" >&2
    echo "gkapl: gk build failed" >&2
    exit 1
  fi
fi
if [ ! -x "$TMP/src/gk" ]; then
  echo "gkapl: gk build produced no ./gk binary" >&2
  exit 1
fi

mkdir -p "$DIR"
cp "$TMP/src/gk" "$BIN.tmp.$$"
chmod 0755 "$BIN.tmp.$$"
mv "$BIN.tmp.$$" "$BIN"
printf '%s\n' "$VERSION" > "$DIR/GK_VERSION"
printf '%s\n' "$BIN"
