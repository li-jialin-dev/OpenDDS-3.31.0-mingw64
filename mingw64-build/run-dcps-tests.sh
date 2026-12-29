#!/usr/bin/env bash
# Run compiled DCPS tests once in parallel.
#
# Usage:
#   bash mingw64-build/run-dcps-tests.sh <manifest>
#   WORKERS=8 TEST_TIMEOUT=300 bash mingw64-build/run-dcps-tests.sh <manifest>
#
# The manifest contains one test directory per line, relative to the repo root.
# Progress:
#   Get-Content <log-root>\progress.log -Wait
#   Get-Content <log-root>\status.txt -Wait

set -u
shopt -s nullglob

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$HERE/env.sh"
set +e

PERL="$MSYS_BIN/perl"
TIMEOUT="$MSYS_BIN/timeout"
ROOT="$DDS_ROOT"
MANIFEST=${1:-}
WORKERS=${WORKERS:-8}
TEST_TIMEOUT=${TEST_TIMEOUT:-300}

if [ -z "$MANIFEST" ] || [ ! -f "$MANIFEST" ]; then
  echo "ERROR: manifest not found: $MANIFEST" >&2
  exit 1
fi

export PATH="$PREFIX/bin:$MSYS_BIN:$DDS_ROOT/bin:$DDS_ROOT/lib:$ACE_ROOT/bin:$ACE_ROOT/lib:$PATH"
TMP_DIR="$(cd "$ROOT/.." && pwd)/tmp"
mkdir -p "$TMP_DIR"
export TMP="$(cygpath -m "$TMP_DIR")"
export TEMP="$TMP"
export TMPDIR="$TMP_DIR"

STAMP=${RUN_ID:-$(date +%Y%m%d-%H%M%S)}
OUT="$(cd "$ROOT/.." && pwd)/logs/dcps-parallel-tests-$STAMP"
LOGS="$OUT/logs"
STATUS="$OUT/status.txt"
PROGRESS="$OUT/progress.log"
SUMMARY="$OUT/summary.txt"
DONE_FILE="$OUT/.done"
mkdir -p "$LOGS"
: > "$STATUS"
: > "$PROGRESS"
: > "$OUT/results.txt"

mapfile -t TESTS < <(grep -v '^[[:space:]]*$' "$MANIFEST")
TOTAL=${#TESTS[@]}
echo "manifest: $MANIFEST"
echo "tests: $TOTAL"
echo "workers: $WORKERS"
echo "timeout per test: $TEST_TIMEOUT seconds"
echo "logs: $OUT"

safe_name() {
  printf '%s' "$1" | sed 's#[^A-Za-z0-9_.-]#_#g'
}

log_line() {
  printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*" >> "$PROGRESS"
}

run_one() {
  local rel="$1"
  local safe
  safe=$(safe_name "$rel")
  local log="$LOGS/$safe.log"
  log_line "START $rel"
  cd "$ROOT/$rel" || {
    log_line "FAIL $rel cd"
    echo "$rel rc=chdir" >> "$OUT/results.txt"
    return 0
  }
  : > "$log"
  "$TIMEOUT" "$TEST_TIMEOUT" "$PERL" run_test.pl > "$log" 2>&1
  local rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "PASS $rel" >> "$OUT/results.txt"
    log_line "PASS $rel"
  else
    echo "FAIL $rel rc=$rc" >> "$OUT/results.txt"
    log_line "FAIL $rel rc=$rc (log: $log)"
  fi
  return 0
}

(
  while [ ! -f "$DONE_FILE" ]; do
    pass=$(grep -c '^PASS ' "$OUT/results.txt" 2>/dev/null || true)
    fail=$(grep -c '^FAIL ' "$OUT/results.txt" 2>/dev/null || true)
    {
      echo "completed=$((pass + fail))/$TOTAL pass=$pass fail=$fail"
      echo "workers=$WORKERS"
      echo "time=$(date +%H:%M:%S)"
    } > "$STATUS"
    sleep 2
  done
) &
STATUS_PID=$!
trap 'touch "$DONE_FILE"; kill "$STATUS_PID" 2>/dev/null' EXIT

running=0
for rel in "${TESTS[@]}"; do
  run_one "$rel" &
  running=$((running + 1))
  if [ "$running" -ge "$WORKERS" ]; then
    wait -n
    running=$((running - 1))
  fi
done
touch "$DONE_FILE"
kill "$STATUS_PID" 2>/dev/null
wait

pass=$(grep -c '^PASS ' "$OUT/results.txt" 2>/dev/null || true)
fail=$(grep -c '^FAIL ' "$OUT/results.txt" 2>/dev/null || true)

{
  echo "passed=$pass failed=$fail total=$TOTAL"
  echo "finished=$(date '+%Y-%m-%d %H:%M:%S')"
} >> "$SUMMARY"

echo "=== parallel tests finished ==="
echo "passed: $pass"
echo "failed: $fail"
echo "results: $OUT/results.txt"
echo "progress: $PROGRESS"
if [ "$fail" -ne 0 ]; then
  echo "failures:"
  grep '^FAIL ' "$OUT/results.txt" || true
  exit 1
fi
exit 0
