#!/usr/bin/env bash
# Test di convenzione veloci che la CI rifiuta e che in locale si dimenticano (arb, separatori, architettura, colori),
# più i golden quando il ramo tocca lib/ui. Gira da solo come hook pre-push (.githooks/pre-push).
# Uso: scripts/guardie.sh [base]   (base di serie: origin/master)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
# Git lancia gli hook con GIT_DIR & co.: Flutter li eredita, legge il proprio SDK come «0.0.0-unknown» e pub get fallisce (nei worktree).
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_PREFIX
base=${1:-origin/master}
tests=(test/l10n/arb_test.dart test/l10n/typography_test.dart test/l10n/glossary_test.dart test/l10n/error_shape_test.dart test/l10n/no_unused_keys_test.dart test/ui/no_hardcoded_strings_test.dart test/ui/no_separator_literals_test.dart test/ui/architecture_test.dart test/ui/no_stray_colors_test.dart test/ui/no_stray_dims_test.dart test/architecture/ratchet_test.dart)
if git diff --name-only "$base"...HEAD -- lib/ui | grep -q .; then
  tests+=(test/goldens/)
fi
python3 scripts/check_perf_labels.py
# one app version (pubspec) and one Flutter version (.fvmrc)
python3 scripts/check_version.py
bash scripts/ratchet.sh
log=build/guardie.log
sorveglia=~/.claude/scripts/watch.sh
if [ -x "$sorveglia" ]; then
  "$sorveglia" --heavy 5m "$log" -- flutter test "${tests[@]}" || {
    echo "guardie rosse: dettagli in $log" >&2
    exit 1
  }
else
  flutter test "${tests[@]}"
fi
