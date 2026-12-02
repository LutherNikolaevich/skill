#!/usr/bin/env bash
# Install herdr integrations for the harnesses you run inside herdr. Optional: czx works in herdr without it.
#   ./install.sh                     integrations for claude, opencode, pi
#   ./install.sh --tools claude,pi   choose which (any name `herdr integration install` accepts)
#   ./install.sh --dry-run           show what would run, change nothing
# Integrations let herdr resume sessions after a restart, and pi and opencode also report their state directly.
set -euo pipefail

TOOLS="claude,opencode,pi"; DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --tools) [ $# -ge 2 ] || { echo "--tools needs a list" >&2; exit 2; }; TOOLS="$2"; shift ;;
    --dry-run) DRY=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

command -v herdr >/dev/null || { echo "herdr is not on PATH. Install it from https://herdr.dev, then re-run." >&2; exit 1; }

IFS=',' read -r -a NAMES <<< "$TOOLS"
FAIL=0
for n in "${NAMES[@]}"; do
  n="$(printf '%s' "$n" | tr 'A-Z' 'a-z' | tr -d ' ')"
  [ "$n" = "claude-code" ] && n="claude"
  case "$n" in
    ""|[!a-z]*|*[!a-z0-9-]*) echo "invalid integration name: $n" >&2; FAIL=1; continue ;;
  esac
  if [ "$DRY" -eq 1 ]; then echo "would run: herdr integration install $n"; continue; fi
  if herdr integration install "$n"; then echo "herdr integration: $n installed"; else echo "herdr integration: $n failed (is its config folder present?)" >&2; FAIL=1; fi
done

[ "$DRY" -eq 1 ] && { echo "dry run, nothing changed"; exit 0; }
echo "optional: herdr's own skill, for exact CLI details:  npx skills add herdrdev/herdr --skill herdr -g"
echo "restart the agents running in herdr panes to load the integrations."
[ "$FAIL" -eq 0 ]
