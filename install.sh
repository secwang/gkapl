#!/bin/sh
# Convenience wrapper around `make install` for BSD/macOS/Linux shells.
set -eu

PREFIX="${PREFIX:-${HOME}/.local}"
DESTDIR="${DESTDIR:-}"
BUNDLE_GK="${BUNDLE_GK:-1}"
GK_BIN="${GK_BIN:-}"
BREW=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [--prefix DIR] [--destdir DIR] [--no-gk] [--gk PATH]
       ./install.sh --brew

Default --prefix is $HOME/.local, so the command is installed at
$HOME/.local/bin/gkapl and the runtime at $HOME/.local/libexec/gkapl.
--brew taps secwang/gkapl from this repository and installs gkapl with
Homebrew instead (macOS).
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --prefix)
      [ "$#" -ge 2 ] || { echo "install.sh: --prefix needs an argument" >&2; exit 2; }
      PREFIX=$2
      shift 2
      ;;
    --prefix=*)
      PREFIX=${1#--prefix=}
      shift
      ;;
    --destdir)
      [ "$#" -ge 2 ] || { echo "install.sh: --destdir needs an argument" >&2; exit 2; }
      DESTDIR=$2
      shift 2
      ;;
    --destdir=*)
      DESTDIR=${1#--destdir=}
      shift
      ;;
    --no-gk)
      BUNDLE_GK=0
      shift
      ;;
    --gk)
      [ "$#" -ge 2 ] || { echo "install.sh: --gk needs an argument" >&2; exit 2; }
      GK_BIN=$2
      shift 2
      ;;
    --gk=*)
      GK_BIN=${1#--gk=}
      shift
      ;;
    --brew)
      BREW=1
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "install.sh: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [ "$BREW" = 1 ]; then
  command -v brew >/dev/null 2>&1 || { echo "install.sh: brew not found" >&2; exit 1; }
  brew tap secwang/gkapl https://github.com/secwang/gkapl
  exec brew install secwang/gkapl/gkapl
fi

DIR=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
cd "$DIR"
if [ -n "$GK_BIN" ]; then
  exec make install PREFIX="$PREFIX" BINDIR="$PREFIX/bin" \
    LIBEXECDIR="$PREFIX/libexec/gkapl" DESTDIR="$DESTDIR" \
    BUNDLE_GK="$BUNDLE_GK" GK_BIN="$GK_BIN"
fi
exec make install PREFIX="$PREFIX" BINDIR="$PREFIX/bin" \
  LIBEXECDIR="$PREFIX/libexec/gkapl" DESTDIR="$DESTDIR" \
  BUNDLE_GK="$BUNDLE_GK"
