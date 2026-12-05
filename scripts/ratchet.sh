#!/usr/bin/env bash
# Architecture ratchet (task 181.10): current import-cycle counts only (seconds). The ratchet test itself runs in scripts/guardie.sh.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_PREFIX
dart tool/import_cycles.dart
