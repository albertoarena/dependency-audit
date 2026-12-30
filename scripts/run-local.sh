#!/usr/bin/env bash
# Run the audit script on your machine as a dry run: it prints the Slack message
# and changes nothing. The script lives inside .github/workflows/audit.yml.
#
#   scripts/run-local.sh                     # repos from repos.txt
#   REPOS="owner/name" scripts/run-local.sh  # one repo
#
# Needs python3, composer and npm. Uses `gh auth token` to read the repos.
set -euo pipefail
cd "$(dirname "$0")/.."
script=$(mktemp)
trap 'rm -f "$script"' EXIT
sed -n '/# --- audit script start ---/,/# --- audit script end ---/p' .github/workflows/audit.yml \
  | sed 's/^          //' > "$script"
READ_TOKEN="${READ_TOKEN:-$(gh auth token)}" DRY_RUN=true python3 "$script"
