#!/usr/bin/env bash
# MINGW64 + pacman CMake environment for the clean MinGW test build.

set -e

MSYS2_ROOT=${MSYS2_ROOT:-/d/msys64}
PREFIX="$MSYS2_ROOT/mingw64"
MSYS_BIN="$MSYS2_ROOT/usr/bin"

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

export REPO_ROOT
export ACE_ROOT="$REPO_ROOT/ACE_wrappers"
export TAO_ROOT="$ACE_ROOT/TAO"
export MPC_ROOT="$ACE_ROOT/MPC"
export DDS_ROOT="$REPO_ROOT"

export PATH="$PREFIX/bin:$MSYS_BIN:$DDS_ROOT/bin:$DDS_ROOT/lib:$ACE_ROOT/bin:$ACE_ROOT/lib:$PATH"

export CC="$PREFIX/bin/gcc.exe"
export CXX="$PREFIX/bin/g++.exe"
export CMAKE="$PREFIX/bin/cmake.exe"
export PERL="$MSYS_BIN/perl"

TMP_DIR="$REPO_ROOT/../tmp"
mkdir -p "$TMP_DIR"
export TMPDIR="$TMP_DIR"
export TMP="$(cygpath -m "$TMP_DIR")"
export TEMP="$TMP"

echo "REPO_ROOT=$REPO_ROOT"
echo "PREFIX=$PREFIX"
echo "CMAKE=$CMAKE"
echo "CC=$CC"
