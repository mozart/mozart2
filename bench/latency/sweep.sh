#!/usr/bin/env bash
# Runs Latency.oz on several sizes of steps, with one or more builds.
#
#   bench/latency/sweep.sh BUILD_DIR...
#
# Each BUILD_DIR must hold a full build: its own compiler compiles
# Latency.oz into BUILD_DIR/Latency.ozf.  The builds run case by case, so
# their lines can be compared.  See README.md.
set -e
if [ $# -eq 0 ]; then
  echo "usage: $0 BUILD_DIR..." >&2
  exit 2
fi

here=$(cd "$(dirname "$0")" && pwd)
cases=("bigint 3000 10" "bigint 10000 10" "bigint 30000 10" "bigint 100000 10"
       "bigint 300000 5" "string 100000 10" "tuple 100000 10")

for build in "$@"; do
  dir=$(cd "$build" && pwd)
  "$dir/boosthost/emulator/ozemulator" --home "$dir" x-oz://system/Compile.ozf \
    -q -c "$here/Latency.oz" -o "$dir/Latency.ozf"
done

for c in "${cases[@]}"; do
  for build in "$@"; do
    dir=$(cd "$build" && pwd)
    printf '%-20s ' "$build"
    # shellcheck disable=SC2086 # $c is the arguments
    "$dir/boosthost/emulator/ozemulator" --home "$dir" "$dir/Latency.ozf" $c
  done
done
