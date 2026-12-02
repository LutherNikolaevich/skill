#!/usr/bin/env bash
# Measure how often the czx skill is loaded for each query.
# Usage: run_triggers.sh [train|val|all] [runs]      (defaults: all, 3)
# Env:   HARNESS=claude|opencode|pi   (default claude)
#        SKILL_NAME=czx  THRESHOLD=0.5  DEBUG_RAW=1 (print raw output of the first run, then exit)
# Needs: jq, and the CLI for the harness you pick. Cost: queries x runs model calls.
#
# claude:   parses stream-json events for a Skill tool_use naming the skill. Checked against real output.
# pi:       parses `pi -p --mode json` events for a tool_execution_start with toolName "read" whose args
#           mention czx/SKILL.md. The skills list echoed in the system prompt is not counted. The event
#           names come from pi's JSON docs; the args field holding the path is matched by value. Try DEBUG_RAW=1 once.
# opencode: UNVERIFIED heuristic. Looks for a "skill" tool call mentioning the skill name in
#           `opencode run --format json` output. If it reports 0 everywhere, run with DEBUG_RAW=1,
#           look at how a skill load appears, and adjust check_opencode().
set -euo pipefail

SPLIT="${1:-all}"
RUNS="${2:-3}"
HARNESS="${HARNESS:-claude}"
SKILL_NAME="${SKILL_NAME:-czx}"
THRESHOLD="${THRESHOLD:-0.5}"
HERE="$(cd "$(dirname "$0")" && pwd)"
QUERIES="$HERE/trigger_queries.json"

command -v jq >/dev/null || { echo "jq is required" >&2; exit 1; }
case "$HARNESS" in
  claude)   command -v claude   >/dev/null || { echo "the claude CLI is required" >&2; exit 1; } ;;
  opencode) command -v opencode >/dev/null || { echo "the opencode CLI is required" >&2; exit 1; } ;;
  pi)       command -v pi       >/dev/null || { echo "the pi CLI is required" >&2; exit 1; } ;;
  *) echo "HARNESS must be claude, opencode, or pi" >&2; exit 2 ;;
esac

run_raw() {
  case "$HARNESS" in
    claude)   claude -p "$1" --output-format stream-json --verbose 2>/dev/null </dev/null || true ;;
    opencode) opencode run --format json "$1" 2>/dev/null </dev/null || true ;;
    pi)       pi -p --mode json "$1" 2>/dev/null </dev/null || true ;;
  esac
}

check_claude() {
  jq -s -e --arg s "$SKILL_NAME" '
    any(.[]; .type == "assistant" and
      any(.message.content[]?; .type == "tool_use" and .name == "Skill" and ((.input.skill // "") | tostring | test($s))))
  ' >/dev/null 2>&1
}

check_opencode() {
  local raw; raw="$(cat)"
  grep -Eiq '"(tool|name|toolName)"[[:space:]]*:[[:space:]]*"skill"' <<<"$raw" && grep -q "$SKILL_NAME" <<<"$raw"
}

check_pi() {
  jq -R 'fromjson? // empty' 2>/dev/null | jq -s -e --arg s "$SKILL_NAME" '
    any(.[]; .type == "tool_execution_start" and ((.toolName // "") | ascii_downcase) == "read" and
      any(.args | .. | strings; test($s + "/SKILL.md")))
  ' >/dev/null 2>&1
}

triggered() {
  case "$HARNESS" in
    claude)   run_raw "$1" | check_claude ;;
    opencode) run_raw "$1" | check_opencode ;;
    pi)       run_raw "$1" | check_pi ;;
  esac
}

if [ "${DEBUG_RAW:-0}" = 1 ]; then
  first="$(jq -r --arg split "$SPLIT" '[.[] | select($split == "all" or .split == $split)][0].query' "$QUERIES")"
  run_raw "$first"
  exit 0
fi

jq -c --arg split "$SPLIT" '.[] | select($split == "all" or .split == $split)' "$QUERIES" |
while IFS= read -r row; do
  query=$(jq -r '.query' <<<"$row")
  triggers=0
  for _ in $(seq 1 "$RUNS"); do
    if triggered "$query"; then triggers=$((triggers + 1)); fi
  done
  jq --argjson t "$triggers" --argjson r "$RUNS" --argjson th "$THRESHOLD" \
    '. + {triggers: $t, runs: $r, trigger_rate: ($t / $r),
          pass: ((.should_trigger and ($t / $r) > $th) or ((.should_trigger | not) and ($t / $r) < $th))}' \
    <<<"$row"
done | jq -s '{
  results: .,
  summary: {
    queries: length,
    passed: (map(select(.pass)) | length),
    pass_rate: ((map(select(.pass)) | length) / (length | if . == 0 then 1 else . end)),
    failed_ids: (map(select(.pass | not) | .id))
  }
}'
