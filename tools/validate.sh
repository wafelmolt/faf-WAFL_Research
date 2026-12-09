#!/usr/bin/env bash
# mod_info consistency (integer version, uid = prefix + vN, author) for every mod.
set -euo pipefail
cd "$(dirname "$0")/.."
check() { # folder uid-prefix
  local F="mod/$1/mod_info.lua" V
  V=$(sed -n 's/^version = \([0-9]*\)$/\1/p' "$F")
  [ -n "$V" ] || { echo "$1: no integer version"; exit 1; }
  grep -Eq "^uid = \"$2$V\"$" "$F" || { echo "$1: uid != $2$V"; exit 1; }
  grep -q 'author = "Wafèlmolt"' "$F" || { echo "$1: author != Wafèlmolt"; exit 1; }
  echo "$1 v$V"
}
check WAFL_ResearchStation ea3632b8-ebab-wafl-42a1-a288ac51v
check WAFL_ResearchPacingPatch 3116d451-dba1-wafl-4a5e-9d7c2b41rppv
