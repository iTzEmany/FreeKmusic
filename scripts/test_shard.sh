#!/usr/bin/env bash
# Splits the Linux test suite of ci.yml over parallel runners, by file (`flutter test --total-shards`
# cuts inside each file, so every runner would compile all of them).
# Round-robin over the sorted paths spreads each folder (test/ui is half of the time) over the shards.
#   scripts/test_shard.sh <index from 0> <total>   files of one shard
#   scripts/test_shard.sh --check <total>          fails unless every test file is in exactly one shard
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."

all() { find test -name '*_test.dart' | sort; }
shard() { all | awk -v i="$1" -v n="$2" 'NR % n == i'; }

if [ "$1" = --check ]; then
  diff <(all) <(for ((i = 0; i < $2; i++)); do shard "$i" "$2"; done | sort)
  echo "$(all | wc -l) test files, each in exactly one of $2 shards."
else
  shard "$1" "$2" | grep . # an empty list would make `flutter test` run everything
fi
