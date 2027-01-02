#!/bin/sh
# Fetch/build a pinned upstream gk source tarball and cache the sources and
# resulting binary.  Usage:
#   bootstrap-gk.sh            print the cached gk binary (building if needed)
#   bootstrap-gk.sh --sources  print the cached unpacked gk source tree
# Progress goes to stderr; the final path is printed on stdout.
set -eu

ROOT=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
VERSION=$(sed -n '1p' "$ROOT/GK_VERSION" 2>/dev/null || true)
if [ -z "$VERSION" ]; then
  echo "gkapl: GK_VERSION is empty" >&2
  exit 1
fi

MODE=bin
if [ "$#" -gt 0 ]; then
  if [ "$#" -eq 1 ] && [ "$1" = --sources ]; then
    MODE=sources
  else
    echo "usage: bootstrap-gk.sh [--sources]" >&2
    exit 2
  fi
fi

OS=$(uname -s | tr 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' 'abcdefghijklmnopqrstuvwxyz')
ARCH=$(uname -m)
CACHE=${GK_CACHE:-${XDG_CACHE_HOME:-${HOME}/.cache}/gkapl}
DIR="$CACHE/gk-${VERSION}-${OS}-${ARCH}"
BIN="$DIR/gk"
SRC="$CACHE/gk-${VERSION}-src"

SHA=$(awk -v v="$VERSION" '$1 == v { print $2; exit }' "$ROOT/GK_SHA256" 2>/dev/null || true)
if [ -z "$SHA" ]; then
  echo "gkapl: no sha256 pinned for gk $VERSION" >&2
  exit 1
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

PATCH_DIR="$ROOT/patches"
PATCHES="gk-stmt-buffers.patch gk-memory-debug.patch gk-pools.patch gk-stderr.patch"
MANIFEST="$TMP/gk-patch-manifest"
: > "$MANIFEST"
for pname in $PATCHES; do
  p="$PATCH_DIR/$pname"
  [ -f "$p" ] || continue
  printf '%s %s\n' "$pname" "$(sha256_of "$p")" >> "$MANIFEST"
done
PATCH_ID=none
if [ -s "$MANIFEST" ]; then
  PATCH_ID=$(sha256_of "$MANIFEST")
fi

apply_patches() {
  dir=$1
  marker="$dir/.gkapl-gk-patches"
  legacy="$dir/.gkapl-gk-patch"
  for pname in $PATCHES; do
    p="$PATCH_DIR/$pname"
    [ -f "$p" ] || continue
    id=$(sha256_of "$p")
    if [ -f "$marker" ] && grep -Fqx "$pname $id" "$marker" 2>/dev/null; then
      continue
    fi
    if [ ! -f "$marker" ] && [ -f "$legacy" ] && \
       [ "$pname" = "gk-stmt-buffers.patch" ] && \
       [ "$(cat "$legacy" 2>/dev/null || true)" = "$id" ]; then
      printf '%s %s\n' "$pname" "$id" > "$marker"
      continue
    fi
    echo "gkapl: applying gk patch $pname" >&2
    if ! (cd "$dir" && patch -p1 -s < "$p"); then
      echo "gkapl: failed to apply gk patch $pname" >&2
      return 1
    fi
    [ -f "$marker" ] || : > "$marker"
    printf '%s %s\n' "$pname" "$id" >> "$marker"
  done
  return 0
}

if [ "$MODE" = bin ] && [ -x "$BIN" ] && \
   [ "$(cat "$DIR/GK_PATCH" 2>/dev/null || true)" = "$PATCH_ID" ]; then
  printf '%s\n' "$BIN"
  exit 0
fi

ensure_sources() {
  if [ -f "$SRC/gk.h" ]; then
    apply_patches "$SRC" || exit 1
    return 0
  fi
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

  GOT=$(sha256_of "$TGZ")
  if [ "$GOT" != "$SHA" ]; then
    echo "gkapl: gk sha256 mismatch for $VERSION" >&2
    echo "  expected $SHA" >&2
    echo "  got      $GOT" >&2
    exit 1
  fi

  mkdir -p "$CACHE"
  STAGE="$SRC.tmp.$$"
  rm -rf "$STAGE"
  mkdir -p "$STAGE"
  tar -xzf "$TGZ" -C "$STAGE"
  if [ ! -f "$STAGE/gk.h" ]; then
    inner=
    for d in "$STAGE"/*; do
      if [ -d "$d" ] && [ -f "$d/gk.h" ]; then
        if [ -n "$inner" ]; then
          inner=
          break
        fi
        inner=$d
      fi
    done
    if [ -n "$inner" ]; then
      mv "$inner" "$STAGE.inner"
      rm -rf "$STAGE"
      mv "$STAGE.inner" "$STAGE"
    fi
  fi
  if [ ! -f "$STAGE/gk.h" ]; then
    rm -rf "$STAGE"
    echo "gkapl: gk source tarball has no gk.h" >&2
    exit 1
  fi
  if ! apply_patches "$STAGE"; then
    rm -rf "$STAGE"
    exit 1
  fi
  rm -rf "$SRC"
  mv "$STAGE" "$SRC"
}

if [ "$MODE" = sources ]; then
  ensure_sources
  printf '%s\n' "$SRC"
  exit 0
fi

ensure_sources
BUILD="$TMP/src"
mkdir -p "$BUILD"
cp -R "$SRC/." "$BUILD/"

MAKE_BIN=${MAKE:-make}
echo "gkapl: building gk $VERSION (this takes a few seconds)" >&2
if ! (cd "$BUILD" && "$MAKE_BIN") >"$TMP/build.log" 2>&1; then
  if [ "$MAKE_BIN" = make ] && command -v gmake >/dev/null 2>&1; then
    if ! (cd "$BUILD" && gmake) >"$TMP/build.log" 2>&1; then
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
if [ ! -x "$BUILD/gk" ]; then
  echo "gkapl: gk build produced no ./gk binary" >&2
  exit 1
fi

mkdir -p "$DIR"
cp "$BUILD/gk" "$BIN.tmp.$$"
chmod 0755 "$BIN.tmp.$$"
mv "$BIN.tmp.$$" "$BIN"
printf '%s\n' "$VERSION" > "$DIR/GK_VERSION"
printf '%s\n' "$PATCH_ID" > "$DIR/GK_PATCH"
printf '%s\n' "$BIN"
