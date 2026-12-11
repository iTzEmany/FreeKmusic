#!/usr/bin/env bash
# Lists tests that touch real disk, time or network, worst first (task 218.5). Output: count per file and kind.
# Kinds: temp = Directory.systemTemp outside test/support (use tempDir()), now = DateTime.now() (inject a clock),
# net = HttpClient / HttpServer / ServerSocket / Socket.connect (real sockets),
# Usage: bash scripts/real_io_tests.sh [top-N, default 25]
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
grep -rnE "Directory\.systemTemp|DateTime\.now\(\)|HttpClient\(|HttpServer\.bind|ServerSocket\.bind|Socket\.connect|SecureSocket" test --include='*.dart' \
  | grep -v '^test/support/' | grep -v '^test/architecture/' \
  | awk -F: '{
      f=$1; l=$0; k="now"
      if (l ~ /systemTemp/) k="temp"; else if (l ~ /Http|Socket/) k="net"
      c[f" "k]++; t[f]++ }
    END { for (x in c) { split(x, a, " "); printf "%4d %-5s %-5s %s\n", t[a[1]], c[x], a[2], a[1] } }' \
  | sort -rn | awk -v n="${1:-25}" 'NR <= n' # awk reads all input: no SIGPIPE under pipefail
