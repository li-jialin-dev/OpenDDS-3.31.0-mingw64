#!/usr/bin/env bash
# Configure the official ACE/TAO source for MINGW64 and apply the MinGW
# ACE_Time_Value::max_time fix.

set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/env.sh"

if [ ! -d "$ACE_ROOT/ace" ]; then
  echo "ERROR: $ACE_ROOT/ace not found" >&2
  exit 1
fi

cat > "$ACE_ROOT/ace/config.h" <<'EOF'
#include "ace/config-win32.h"
EOF

cat > "$ACE_ROOT/include/makeinclude/platform_macros.GNU" <<'EOF'
TCPU := generic
buildbits = 64
threads = 1
ssl = 0
optimize = 1
debug = 0
fl_reactor = 0
tk_reactor = 0
boost = 0
inline = 0

CCFLAGS += -std=gnu++11
include $(ACE_ROOT)/include/makeinclude/platform_mingw32.GNU
EOF

mkdir -p "$ACE_ROOT/bin/MakeProjectCreator/config"
cat > "$ACE_ROOT/bin/MakeProjectCreator/config/default.features" <<'EOF'
qos=0
ssl=0
ipv6=0
EOF

if ! grep -q "MinGW's timeval stores tv_sec" "$ACE_ROOT/ace/Time_Value.cpp"; then
  patch -p1 -d "$ACE_ROOT" < "$HERE/patches/ace-6.5.21-mingw-max-time.patch"
fi

echo "Prepared ACE/TAO configuration:"
echo "  $ACE_ROOT/ace/config.h"
echo "  $ACE_ROOT/include/makeinclude/platform_macros.GNU"
echo "  $ACE_ROOT/bin/MakeProjectCreator/config/default.features"
