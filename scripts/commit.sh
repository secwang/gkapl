#!/bin/sh
# 7-char (GitHub-style) commit of this source tree: git if present, else one GitHub API fetch.
set -eu
ROOT=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
h=$(git -C "$ROOT" rev-parse HEAD 2>/dev/null || true)
if [ -z "$h" ]; then
  h=$(curl -fsSL --max-time 10 https://api.github.com/repos/secwang/gkapl/commits/main 2>/dev/null | sed -n 's/^  "sha": "\([0-9a-f]*\)".*/\1/p' | head -1 || true)
fi
printf '%s\n' "${h:-unknown}" | cut -c1-7
