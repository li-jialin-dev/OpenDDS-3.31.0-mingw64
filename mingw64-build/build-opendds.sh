#!/usr/bin/env bash
# Configure and build OpenDDS 3.31.0 with MINGW64 pacman CMake.

set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/env.sh"

ACTION=${1:-all}
JOBS=${JOBS:-2}
BUILD_DIR="$REPO_ROOT/build-mingw64-official"

if [ ! -x "$CMAKE" ]; then
  echo "ERROR: pacman MINGW64 CMake not found: $CMAKE" >&2
  exit 1
fi

if [ "$ACTION" = "configure" ] || [ "$ACTION" = "all" ]; then
  ACE_WIN=$(cygpath -m "$ACE_ROOT")
  TAO_WIN=$(cygpath -m "$TAO_ROOT")
  RAPIDJSON_OPT=()
  if [ -n "${OPENDDS_RAPIDJSON:-}" ]; then
    RAPIDJSON_OPT=(-DOPENDDS_RAPIDJSON="$(cygpath -m "$OPENDDS_RAPIDJSON")")
  fi
  echo "CMake: $("$CMAKE" --version | head -1)"
  echo "C compiler: $("$CC" --version | head -1)"
  echo "C++ compiler: $("$CXX" --version | head -1)"
  "$CMAKE" -S "$DDS_ROOT" -B "$BUILD_DIR" \
    -G "MinGW Makefiles" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER="$(cygpath -m "$CC")" \
    -DCMAKE_CXX_COMPILER="$(cygpath -m "$CXX")" \
    -DCMAKE_C_STANDARD=11 \
    -DCMAKE_CXX_STANDARD=17 \
    -DOPENDDS_ACE="$ACE_WIN" \
    -DOPENDDS_TAO="$TAO_WIN" \
    ${RAPIDJSON_OPT[@]+"${RAPIDJSON_OPT[@]}"} \
    -DOPENDDS_BUILD_TESTS=OFF \
    -DOPENDDS_BUILD_EXAMPLES=ON \
    -DBUILD_SHARED_LIBS=ON \
    -DOPENDDS_CMAKE_VERBOSE=ON \
    -DCMAKE_CXX_STANDARD_LIBRARIES="-lkernel32 -luser32 -lgdi32 -lwinspool -lshell32 -lole32 -loleaut32 -luuid -lcomdlg32 -ladvapi32 -lws2_32 -lmswsock -liphlpapi -lnetapi32 -lwsock32" \
    -DCMAKE_C_STANDARD_LIBRARIES="-lkernel32 -luser32 -lgdi32 -lwinspool -lshell32 -lole32 -loleaut32 -luuid -lcomdlg32 -ladvapi32 -lws2_32 -lmswsock -liphlpapi -lnetapi32 -lwsock32"
fi

if [ "$ACTION" = "build" ] || [ "$ACTION" = "all" ]; then
  # MinGW loads DLLs from PATH (not LD_LIBRARY_PATH); generated tools such as
  # opendds_idl need libOpenDDS_Util.dll from the build tree at build time.
  export PATH="$BUILD_DIR/bin:$BUILD_DIR/lib:$PATH"
  "$CMAKE" --build "$BUILD_DIR" --parallel "$JOBS"
fi

echo
echo "=== OpenDDS MINGW64 pacman-CMake action '$ACTION' finished ==="
