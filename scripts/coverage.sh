#!/usr/bin/env bash
# Coverage of the given tests (all of them when none): writes build/coverage/lcov.info, prints its path
# and a per-folder line report (lines hit / lines found under lib/). Usage: bash scripts/coverage.sh [test files or dirs]
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
out=build/coverage/lcov.info
mkdir -p build/coverage
flutter test --coverage --coverage-path "$out" "$@"
echo "lcov: $PWD/$out"
awk -F: '
  /^SF:/ { f = substr($0, 4); n = split(f, a, "/"); d = a[1]; for (i = 2; i < n && i <= 3; i++) d = d "/" a[i] }
  /^LF:/ { found[d] += $2; tf += $2 }
  /^LH:/ { hit[d] += $2; th += $2 }
  END {
    for (d in found) printf "%6.1f%%  %5d/%-6d %s\n", 100 * hit[d] / found[d], hit[d], found[d], d | "sort -k3"
    close("sort -k3")
    if (tf) printf "%6.1f%%  %5d/%-6d TOTAL\n", 100 * th / tf, th, tf
  }' "$out"
