#!/usr/bin/env bash
# czx test suite. Every case runs in a throwaway HOME and project directory. No network, no model calls.
#   ./tests/run.sh            run everything
#   ./tests/run.sh install    run only cases whose name contains "install"
# Needs bash and jq. Exit status is the number of failed checks, capped at 1.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FILTER="${1:-}"
PASS=0; FAILN=0; SKIP=0
ORIG_HOME="$HOME"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
HAVE_JQ=1; command -v jq >/dev/null 2>&1 || HAVE_JQ=0

pass() { PASS=$((PASS+1)); }
fail() { FAILN=$((FAILN+1)); echo "    FAIL: $*"; }
check() { local msg="$1"; shift; if "$@" >/dev/null 2>&1; then pass; else fail "$msg"; fi; }
check_not() { local msg="$1"; shift; if "$@" >/dev/null 2>&1; then fail "$msg"; else pass; fi; }

sandbox() {
  SB="$(mktemp -d "$WORK/case.XXXXXX")"
  export HOME="$SB/home"
  mkdir -p "$HOME" "$SB/proj"
  cd "$SB/proj" || exit 1
  unset CLAUDE_HOME OPENCODE_HOME PI_CODING_AGENT_DIR HERMES_HOME XDG_CONFIG_HOME
  export TERM=xterm NO_COLOR=1
}

inst() { bash "$ROOT/install.sh" "$@" </dev/null >"$SB/out.txt" 2>&1; }
tree_sum() { (cd "$1" && find . -type f -print0 | sort -z | xargs -0 cksum 2>/dev/null); }
count_entries() { find "$1" -mindepth 1 | wc -l | tr -d ' '; }

run_case() {
  local name="$1"
  if [ -n "$FILTER" ] && [[ "$name" != *"$FILTER"* ]]; then return; fi
  echo "- $name"
  (
    "case_$name"
    echo "$PASS $FAILN $SKIP" > "$WORK/counts.$name"
  )
  read -r p f s < "$WORK/counts.$name"
  PASS=$p; FAILN=$f; SKIP=$s
}

need_jq() { if [ "$HAVE_JQ" -eq 0 ]; then SKIP=$((SKIP+1)); echo "    skip: jq not installed"; return 1; fi; }

case_static_checks() {
  check "lint passes" bash "$ROOT/evals/lint.sh"
  check "version flag prints VERSION" test "$(bash "$ROOT/install.sh" --version)" = "czx $(cat "$ROOT/VERSION")"
  check "help prints usage" bash "$ROOT/install.sh" --help
  bash "$ROOT/install.sh" --bogus >/dev/null 2>&1; check "unknown flag exits 2" test $? -eq 2
  sandbox
  bash "$ROOT/install.sh" </dev/null >/dev/null 2>&1; check "no tty and no --tools exits 2" test $? -eq 2
  bash "$ROOT/install.sh" --tools nonsense </dev/null >/dev/null 2>&1; check "unknown tool exits 2" test $? -eq 2
}

case_eval_files() {
  need_jq || return 0
  check "trigger queries have the expected fields" jq -e 'all(.[]; has("id") and has("query") and has("should_trigger"))' "$ROOT/evals/trigger_queries.json"
  check "trigger queries have both classes" jq -e '(map(select(.should_trigger)) | length) > 5 and (map(select(.should_trigger | not)) | length) > 5' "$ROOT/evals/trigger_queries.json"
  check "output evals have prompt and must" jq -e 'all(.[]; has("id") and has("prompt") and has("must"))' "$ROOT/evals/output_evals.json"
  check "output eval ids are unique" jq -e '(map(.id) | length) == (map(.id) | unique | length)' "$ROOT/evals/output_evals.json"
}

case_install_roundtrip_keeps_user_files() {
  need_jq || return 0
  sandbox
  mkdir -p "$HOME/.claude" "$HOME/.pi/agent" "$HOME/.hermes" "$HOME/.config/opencode"
  printf '%s\n' '{"theme":"dark","hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"/usr/local/bin/mine"}]}]}}' > "$HOME/.claude/settings.json"
  printf 'my pi rules\n' > "$HOME/.pi/agent/AGENTS.md"
  printf '# my soul\n' > "$HOME/.hermes/SOUL.md"
  printf '%s\n' '{"$schema":"https://opencode.ai/config.json","theme":"x","instructions":["MY.md"]}' > "$HOME/.config/opencode/opencode.json"
  mkdir -p "$SB/orig"
  cp "$HOME/.claude/settings.json" "$SB/orig/settings.json"
  cp "$HOME/.pi/agent/AGENTS.md" "$SB/orig/AGENTS.md"
  cp "$HOME/.hermes/SOUL.md" "$SB/orig/SOUL.md"
  cp "$HOME/.config/opencode/opencode.json" "$SB/orig/opencode.json"

  inst --tools all --reminder --guardrails; check "install all exits 0" test $? -eq 0
  check "claude skill installed" test -f "$HOME/.claude/skills/czx/SKILL.md"
  check "claude hooks are executable" test -x "$HOME/.claude/hooks/czx-session-start.sh" -a -x "$HOME/.claude/hooks/czx-block-dangerous-git.sh"
  check "settings keep the user's theme" jq -e '.theme == "dark"' "$HOME/.claude/settings.json"
  check "settings keep the user's own hook" jq -e '[.hooks.PreToolUse[].hooks[].command] | index("/usr/local/bin/mine") != null' "$HOME/.claude/settings.json"
  check "settings gain the czx session hook" jq -e '[.hooks.SessionStart[].hooks[].command] | any(contains("czx-session-start"))' "$HOME/.claude/settings.json"
  check "opencode skill is shared, not duplicated" test ! -e "$HOME/.config/opencode/skills/czx"
  check "opencode keeps the user's instructions entry" jq -e '.instructions | index("MY.md") != null' "$HOME/.config/opencode/opencode.json"
  check "opencode lists the reminder" jq -e '.instructions | any(endswith("czx-bootstrap.md"))' "$HOME/.config/opencode/opencode.json"
  check "pi keeps the user's text" grep -q 'my pi rules' "$HOME/.pi/agent/AGENTS.md"
  check "pi has the reminder block" grep -q 'czx:start' "$HOME/.pi/agent/AGENTS.md"
  check "hermes keeps the user's text" grep -q 'my soul' "$HOME/.hermes/SOUL.md"
  check "hermes has the reminder block" grep -q 'czx:start' "$HOME/.hermes/SOUL.md"
  check "hermes skill installed" test -f "$HOME/.hermes/skills/czx/SKILL.md"
  check "universal skill installed" test -f "$HOME/.agents/skills/czx/SKILL.md"
  bash "$ROOT/install.sh" --doctor >"$SB/doctor.txt" 2>&1; check "doctor is clean after install" test $? -eq 0

  before="$(tree_sum "$HOME")"
  inst --tools all --reminder --guardrails
  check "a second install changes nothing" test "$before" = "$(tree_sum "$HOME")"

  inst --uninstall --tools all; check "uninstall exits 0" test $? -eq 0
  check "claude settings restored byte for byte" cmp -s "$SB/orig/settings.json" "$HOME/.claude/settings.json"
  check "pi context restored byte for byte" cmp -s "$SB/orig/AGENTS.md" "$HOME/.pi/agent/AGENTS.md"
  check "hermes SOUL.md restored byte for byte" cmp -s "$SB/orig/SOUL.md" "$HOME/.hermes/SOUL.md"
  check "opencode config restored byte for byte" cmp -s "$SB/orig/opencode.json" "$HOME/.config/opencode/opencode.json"
  check "only the four user files remain" test "$(find "$HOME" -type f | wc -l | tr -d ' ')" -eq 4
  check_not "no czx text is left anywhere" grep -rqi czx "$HOME"
  check_not "no backups are left" find "$HOME" -name '*.czx-backup' -print -quit | grep -q .
}

case_install_into_empty_home_leaves_no_trace() {
  need_jq || return 0
  sandbox
  inst --tools all --reminder --guardrails
  check "install into an empty home works" test -f "$HOME/.claude/skills/czx/SKILL.md"
  inst --uninstall --tools all
  check "uninstall exits 0" test $? -eq 0
  check "home folder is empty again" test "$(count_entries "$HOME")" -eq 0
}

case_project_scope() {
  sandbox
  inst --project --tools all; check "project install exits 0" test $? -eq 0
  check "claude project skill" test -f "$SB/proj/.claude/skills/czx/SKILL.md"
  check "pi shares the universal copy" test ! -e "$SB/proj/.pi"
  check "universal project skill" test -f "$SB/proj/.agents/skills/czx/SKILL.md"
  check "hermes shares the universal copy" test ! -e "$SB/proj/.hermes"
  check "home folder untouched" test "$(count_entries "$HOME")" -eq 0
  bash "$ROOT/install.sh" --doctor --project >/dev/null 2>&1; check "project doctor does not fail" test $? -eq 0
  inst --uninstall --project --tools all
  check "project folder is empty again" test "$(count_entries "$SB/proj")" -eq 0
  inst --project --tools hermes
  check "hermes alone gets its own project copy" test -f "$SB/proj/.hermes/skills/czx/SKILL.md"
}

case_dry_run_changes_nothing() {
  sandbox
  inst --tools all --reminder --dry-run; check "dry run exits 0" test $? -eq 0
  check "home untouched by dry run" test "$(count_entries "$HOME")" -eq 0
  mkdir -p "$HOME/.agents"; inst --tools claude
  before="$(tree_sum "$HOME")"
  inst --uninstall --tools all --dry-run
  check "uninstall dry run removes nothing" test "$before" = "$(tree_sum "$HOME")"
}

case_invalid_json_is_refused() {
  need_jq || return 0
  sandbox
  mkdir -p "$HOME/.claude"
  printf '{ not json' > "$HOME/.claude/settings.json"
  cp "$HOME/.claude/settings.json" "$SB/bad.json"
  inst --tools claude --reminder
  check "broken settings.json is left exactly as it was" cmp -s "$SB/bad.json" "$HOME/.claude/settings.json"
}

case_hermes_never_creates_soul() {
  sandbox
  inst --tools hermes --reminder
  check "skill is installed" test -f "$HOME/.hermes/skills/czx/SKILL.md"
  check "SOUL.md is not created" test ! -e "$HOME/.hermes/SOUL.md"
}

case_doctor_and_update() {
  sandbox
  inst --tools universal
  bash "$ROOT/install.sh" --doctor >/dev/null 2>&1; check "doctor passes on a fresh install" test $? -eq 0
  echo "drift" >> "$HOME/.agents/skills/czx/SKILL.md"
  out="$(bash "$ROOT/install.sh" --doctor 2>&1)"
  check "doctor notices a stale copy" grep -q 'differs' <<<"$out"
  inst --update; check "update exits 0" test $? -eq 0
  check "update restores the skill" diff -rq "$ROOT/skill/czx" "$HOME/.agents/skills/czx"
  rm -rf "$HOME/.agents/skills/czx/branches"
  bash "$ROOT/install.sh" --doctor >/dev/null 2>&1; check "doctor fails on a broken copy" test $? -ne 0
  inst --uninstall --tools universal
  inst --update; check "update with nothing installed exits 0" test $? -eq 0
}

case_guardrail_hook() {
  need_jq || return 0
  local g="$ROOT/claude-code/block-dangerous-git.sh" cmd rc
  hook() { printf '{"tool_input":{"command":%s}}' "$(jq -Rn --arg c "$1" '$c')" | bash "$g" >/dev/null 2>&1; }
  for cmd in 'git push origin main' 'git push' 'git reset --hard HEAD~1' 'git clean -fd' 'git branch -D old' 'git checkout .' 'git restore .' 'ls && git push' 'git -C repo push'; do
    hook "$cmd"; rc=$?; check "blocks: $cmd" test "$rc" -eq 2
  done
  for cmd in 'git status' 'git commit -m "fix push bug"' 'git diff --stat' 'git log --oneline' 'echo hello' 'git checkout main' 'git branch -d merged'; do
    hook "$cmd"; rc=$?; check "allows: $cmd" test "$rc" -eq 0
  done
}

case_session_start_hook() {
  need_jq || return 0
  local out
  out="$(bash "$ROOT/claude-code/session-start.sh")"
  check "hook prints valid JSON" jq -e . <<<"$out"
  check "hook names the SessionStart event" jq -e '.hookSpecificOutput.hookEventName == "SessionStart"' <<<"$out"
  check "hook context mentions czx" jq -e '.hookSpecificOutput.additionalContext | contains("czx")' <<<"$out"
}

case_detect_checks_script() {
  sandbox
  local s="$ROOT/skill/czx/scripts/detect-checks.sh"
  printf '%s\n' '{"scripts":{"test":"x","lint":"y"}}' > package.json
  out="$(bash "$s" . 2>&1)"
  check "finds the npm test script" grep -q 'npm test' <<<"$out"
  check "finds the npm lint script" grep -q 'npm run lint' <<<"$out"
  mkdir -p "$SB/empty"
  bash "$s" "$SB/empty" >/dev/null 2>&1; check "empty directory does not crash" test $? -eq 0
}

case_plain_menu() {
  sandbox
  printf '1\n1\nb\n2\n5\n1\n' | bash "$ROOT/install.sh" --plain >"$SB/out.txt" 2>&1
  check "plain menu: back then project scope installs into the project" test -f "$SB/proj/.agents/skills/czx/SKILL.md"
  check "plain menu: home folder untouched" test "$(count_entries "$HOME")" -eq 0
  printf '2\n2\n\n1\n' | bash "$ROOT/install.sh" --plain >"$SB/out.txt" 2>&1
  check "plain menu: uninstall removes the project install" test "$(count_entries "$SB/proj")" -eq 0
  printf '1\n1\nq\n' | bash "$ROOT/install.sh" --plain >"$SB/out.txt" 2>&1
  check "plain menu: q cancels with status 130" test $? -eq 130
  check "plain menu: cancel changes nothing" test "$(count_entries "$HOME")" -eq 0
}

case_distribution_manifests() {
  need_jq || return 0
  check "plugin manifest is valid JSON" jq -e '.name == "czx"' "$ROOT/.claude-plugin/plugin.json"
  check "plugin version matches VERSION" test "$(jq -r .version "$ROOT/.claude-plugin/plugin.json")" = "$(cat "$ROOT/VERSION")"
  check "marketplace lists czx" jq -e '.plugins[] | select(.name == "czx")' "$ROOT/.claude-plugin/marketplace.json"
  check "plugin hooks file is valid" jq -e '.hooks.SessionStart | length > 0' "$ROOT/hooks/hooks.json"
  check "pi package version matches VERSION" test "$(jq -r .version "$ROOT/package.json")" = "$(cat "$ROOT/VERSION")"
  check "pi package points at the skill folder" test -f "$ROOT/$(jq -r '.pi.skills[0]' "$ROOT/package.json")/czx/SKILL.md"
  if command -v claude >/dev/null 2>&1; then
    check "claude plugin validate passes" claude plugin validate "$ROOT"
  else
    SKIP=$((SKIP+1)); echo "    skip: claude CLI not installed"
  fi
}

CASES="static_checks eval_files install_roundtrip_keeps_user_files install_into_empty_home_leaves_no_trace project_scope dry_run_changes_nothing invalid_json_is_refused hermes_never_creates_soul doctor_and_update guardrail_hook session_start_hook detect_checks_script plain_menu distribution_manifests"
for c in $CASES; do run_case "$c"; done

cd "$ORIG_HOME" 2>/dev/null || true
echo
echo "$PASS passed, $FAILN failed, $SKIP skipped"
[ "$FAILN" -eq 0 ]
