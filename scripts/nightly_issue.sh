#!/usr/bin/env bash
# Usage: nightly_issue.sh "<title>" "<body>". Comments on the open issue with the
# same title, else opens one. Closes nothing. Needs GH_TOKEN and `issues: write`.
set -euo pipefail
title="$1"; body="$2"
n=$(gh issue list --state open --search "\"$title\" in:title" --json number,title \
  --jq "map(select(.title == \"$title\")) | .[0].number // empty")
if [ -n "$n" ]; then gh issue comment "$n" --body "$body"; else gh issue create --title "$title" --body "$body"; fi
