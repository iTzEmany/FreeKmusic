#!/usr/bin/env bash
# Compares each fork in third_party/ with its pristine pub.dev base (from the pub cache):
# a changed/added/removed file not listed in the fork's MODIFICHE.md fails the check.
# Also prints the latest upstream version (information; "AHEAD" lines feed the weekly deps job).
# Usage: scripts/check_forks.sh   (exit 1 on unlisted differences)
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
for dir in third_party/*; do
  [ -d "$dir" ] || continue
  pkg=$(basename "$dir")
  notes="$dir/MODIFICHE.md"
  base=$(sed -n 's/^Base: `[a-z_0-9]*` \([0-9][^ ]*\).*/\1/p' "$notes" 2>/dev/null | head -1)
  if [ -z "$base" ]; then echo "FAIL $pkg: no «Base: \`$pkg\` <version>» line in $notes"; fail=1; continue; fi
  basedir="$HOME/.pub-cache/hosted/pub.dev/$pkg-$base"
  [ -d "$basedir" ] || dart pub cache add "$pkg" --version "$base" >/dev/null 2>&1
  [ -d "$basedir" ] || { echo "FAIL $pkg: base $base not in the pub cache"; fail=1; continue; }
  # File-list bullets only: "- `path`, `path2`: why" -> the backticked tokens before the first ": ".
  listed=$(grep '^- `' "$notes" | sed 's/: .*//' | grep -o '`[^`]*`' | tr -d '`')
  # Build artifacts, generated trees and empty directories are not modifications.
  while IFS= read -r line; do
    case "$line" in
      "Files "*" differ") f=${line#* and }; f=${f% differ}; f=${f#$dir/} ;;
      "Only in "*) f=${line#Only in }; f=${f%%: *}/${f#*: }
        # A directory with no file inside is not a difference: git does not track empty dirs.
        [ -d "$f" ] && [ -z "$(find "$f" -type f -print -quit)" ] && continue
        f=${f#$dir/}; f=${f#$basedir/} ;;
      *) continue ;;
    esac
    ok=0; [ "$f" = MODIFICHE.md ] && continue
    while IFS= read -r t; do
      case "$t" in */) [[ "$f/" == "$t"* ]] && ok=1 ;; *) [ "$f" = "$t" ] && ok=1 ;; esac
    done <<<"$listed"
    [ $ok = 1 ] || { echo "FAIL $pkg: $f differs from $pkg $base and is not listed in $notes"; fail=1; }
  done < <(diff -rq -x build -x .dart_tool -x target -x .git "$basedir" "$dir" 2>&1)
  latest=$(curl -fsS --max-time 20 "https://pub.dev/api/packages/$pkg" 2>/dev/null | python3 -c 'import sys,json;print(json.load(sys.stdin)["latest"]["version"])' 2>/dev/null || echo "?")
  if [ "$latest" != "?" ] && [ "$latest" != "$base" ]; then echo "AHEAD $pkg: base $base, upstream $latest"; else echo "ok $pkg: base $base, upstream $latest"; fi
done
exit $fail
