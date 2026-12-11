#!/usr/bin/env bash
# Usage: scripts/report_retries.sh <flutter-test-log>
# test_api (invoker.dart) prints a line «Retry: <test name>» each time a failed test is run again (dart_test.yaml
# `retry`). Turns them into job warnings and a step summary; never fails the job.
log="${1:?log file}"
names=$(grep -E '^Retry: ' "$log" | sed 's/^Retry: //' | sort | uniq -c || true)
[ -z "$names" ] && { echo "No test was retried."; exit 0; }
while read -r n name; do
  echo "::warning title=RETRIED::RETRIED: $name (x$n): add it to docs/flaky.md and fix the root cause"
done <<< "$names"
{ echo "### Retried tests (flaky, see docs/flaky.md)"; echo; echo '```'; echo "$names"; echo '```'; } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
exit 0
