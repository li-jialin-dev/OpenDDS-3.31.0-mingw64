#!/usr/bin/env bash
# Build official ACE 6.5.21 / TAO 2.5.21 with MSYS2 MINGW64 MinGW.

set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/env.sh"

JOBS=${JOBS:-1}
ACE_MAKE="$MSYS_BIN/make"

if [ ! -f "$ACE_ROOT/bin/mwc.pl" ]; then
  echo "ERROR: ACE MPC not found at $ACE_ROOT/bin/mwc.pl" >&2
  exit 1
fi

cd "$ACE_ROOT"
"$PERL" bin/mwc.pl -type gnuace "$DDS_ROOT/ACE_TAO_for_OpenDDS.mwc"

cd "$DDS_ROOT"
# GNUmakefile recursion and jobserver need the MSYS make exported as MAKE.
export MAKE="$ACE_MAKE"
"$ACE_MAKE" -j"$JOBS"

find "$ACE_ROOT" -name "*.dll.a" -not -path "$ACE_ROOT/lib/*" -exec cp -f {} "$ACE_ROOT/lib/" \;
find "$ACE_ROOT" -name "*.dll" -not -path "$ACE_ROOT/lib/*" -exec cp -f {} "$ACE_ROOT/lib/" \;

echo
echo "=== official ACE/TAO MINGW64 build finished ==="
ls -l "$ACE_ROOT/bin/tao_idl.exe" "$ACE_ROOT/bin/ace_gperf.exe" 2>/dev/null || true
ls -l "$ACE_ROOT/lib/libACE.dll" "$ACE_ROOT/lib/libACE.dll.a" "$ACE_ROOT/lib/libTAO.dll" "$ACE_ROOT/lib/libTAO.dll.a" 2>/dev/null || true
