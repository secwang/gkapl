#!/bin/sh
# Convenience wrapper around `make install` for BSD/macOS/Linux shells.
set -eu

if [ -z "${PREFIX:-}" ]; then
  case "$(uname -s)" in
    OpenBSD|FreeBSD) PREFIX=/usr/local ;;
    *) PREFIX="${HOME}/.local" ;;
  esac
fi
DESTDIR="${DESTDIR:-}"
BREW=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [--prefix DIR] [--destdir DIR]
       ./install.sh --brew

Default --prefix is $HOME/.local, so the command is installed at
$HOME/.local/bin/gkapl and the runtime at $HOME/.local/libexec/gkapl.
On OpenBSD and FreeBSD the default prefix is /usr/local, so the command is
/usr/local/bin/gkapl and the runtime is /usr/local/libexec/gkapl.
Every install bundles the pinned gk binary.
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
exec make install PREFIX="$PREFIX" DESTDIR="$DESTDIR"
