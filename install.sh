#!/usr/bin/env bash
# czx installer. Run it and pick where to install: Claude Code, opencode, pi, Universal (any mix).
#   ./install.sh                         interactive menu
#   ./install.sh --tools claude,pi       skip the menu (claude, opencode, pi, universal, all)
#   --project                            install into the current directory instead of your home
#   --reminder | --no-reminder           add or skip the "always load czx" reminder (default: add)
#   --guardrails                         Claude Code only: also block git push, reset --hard, clean -f, branch -D (off by default)
#   --uninstall                          remove everything czx added (menu if no --tools; add --project or --herdr as needed)
#   --herdr | --no-herdr                 also run `herdr integration install` for the chosen tools (asked only if herdr is on PATH)
#   --dry-run                            show what would run, change nothing
#   --plain                              numbered prompts instead of the arrow-key menu
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
IDS=(claude opencode pi universal)
LABELS=("Claude Code" "opencode" "pi" "Universal (~/.agents/skills, any tool)")
SEL=(0 0 0 0)
MULTI_TITLE="Install czx for"
PLAIN_FLAG=0; TOOLS=""; PROJECT=-1; REMINDER=-1; REM=(-1 -1 -1); GUARD=-1; HERDR=-1; UNINSTALL=-1; DRY=0; PLAIN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --tools) [ $# -ge 2 ] || { echo "--tools needs a list" >&2; exit 2; }; TOOLS="$2"; shift ;;
    --all) TOOLS="all" ;;
    --project) PROJECT=1 ;;
    --reminder) REMINDER=1 ;;
    --no-reminder) REMINDER=0 ;;
    --guardrails) GUARD=1 ;;
    --no-guardrails) GUARD=0 ;;
    --herdr) HERDR=1 ;;
    --uninstall) UNINSTALL=1 ;;
    --no-herdr) HERDR=0 ;;
    --dry-run) DRY=1 ;;
    --plain) PLAIN=1; PLAIN_FLAG=1 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

[ -f "$HERE/skill/czx/SKILL.md" ] || { echo "skill source not found at $HERE/skill/czx" >&2; exit 1; }

idx_of() { local i; for i in 0 1 2 3; do [ "${IDS[$i]}" = "$1" ] && { echo "$i"; return 0; }; done; return 1; }

set_tools() {
  local list="$1" t i
  if [ "$list" = "all" ]; then SEL=(1 1 1 1); return; fi
  IFS=',' read -r -a arr <<< "$list"
  for t in "${arr[@]}"; do
    t="$(printf '%s' "$t" | tr 'A-Z' 'a-z' | tr -d ' ')"
    [ "$t" = "claude-code" ] && t="claude"
    i="$(idx_of "$t")" || { echo "unknown tool: $t (use claude, opencode, pi, universal, all)" >&2; exit 2; }
    SEL[$i]=1
  done
}

any_selected() { local i; for i in 0 1 2 3; do [ "${SEL[$i]}" -eq 1 ] && return 0; done; return 1; }

INTERACTIVE=1
{ [ -t 0 ] && [ -t 1 ]; } || INTERACTIVE=0
[ "${TERM:-dumb}" = "dumb" ] && PLAIN=1

if [ -n "$TOOLS" ]; then
  set_tools "$TOOLS"
  [ "$PROJECT" -eq -1 ] && PROJECT=0
  [ "$GUARD" -eq -1 ] && GUARD=0
  [ "$HERDR" -eq -1 ] && HERDR=0
elif [ "$INTERACTIVE" -eq 0 ] && [ "$PLAIN_FLAG" -eq 0 ] && [ "$UNINSTALL" -ne 1 ]; then
  echo "not a terminal and no --tools given. Example: ./install.sh --tools claude,opencode" >&2
  exit 2
fi

# ---------- interactive screens ----------
if [ -t 1 ]; then B=$'\033[1m'; D=$'\033[2m'; G=$'\033[32m'; R=$'\033[0m'; else B=""; D=""; G=""; R=""; fi

read_key() {
  local k rest
  IFS= read -rsn1 k || { echo EOF; return; }
  if [ "$k" = $'\033' ]; then
    rest=""
    IFS= read -rsn2 -t 1 rest || true
    case "$rest" in
      '[A') echo UP ;; '[B') echo DOWN ;; *) echo ESC ;;
    esac
    return
  fi
  case "$k" in
    ' ') echo SPACE ;;
    '') echo ENTER ;;
    q|Q) echo QUIT ;;
    a|A) echo ALL ;;
    k) echo UP ;;
    j) echo DOWN ;;
    *) echo OTHER ;;
  esac
}

cleanup_tty() { printf '\033[?25h'; stty echo 2>/dev/null || true; }

menu_multi() {
  local cur=0 key i mark ptr lines=$(( ${#IDS[@]} + 4 ))
  trap cleanup_tty EXIT
  printf '\033[?25l'
  stty -echo 2>/dev/null || true
  local first=1
  while :; do
    [ "$first" -eq 0 ] && printf '\033[%dA' "$lines"
    first=0
    printf '\r\033[K%s%s:%s\n' "$B" "$MULTI_TITLE" "$R"
    printf '\r\033[K%s up/down move, space toggle, a all, enter confirm, q quit%s\n' "$D" "$R"
    printf '\r\033[K\n'
    for i in 0 1 2 3; do
      [ "${SEL[$i]}" -eq 1 ] && mark="${G}[x]${R}" || mark="[ ]"
      [ "$i" -eq "$cur" ] && ptr=">" || ptr=" "
      printf '\r\033[K %s %s %s\n' "$ptr" "$mark" "${LABELS[$i]}"
    done
    printf '\r\033[K'
    key="$(read_key)"
    case "$key" in
      UP) cur=$(( (cur + 3) % 4 )) ;;
      DOWN) cur=$(( (cur + 1) % 4 )) ;;
      SPACE) SEL[$cur]=$(( 1 - SEL[$cur] )) ;;
      ALL) SEL=(1 1 1 1) ;;
      QUIT|EOF) cleanup_tty; trap - EXIT; echo; echo "cancelled"; exit 130 ;;
      ENTER)
        if any_selected; then break; fi
        printf '\r\033[K%spick at least one%s' "$D" "$R" ;;
    esac
  done
  cleanup_tty; trap - EXIT
  echo
}

menu_choice() {
  local title="$1" a="$2" b="$3" cur=0 key lines=5 first=1 ptr0 ptr1
  trap cleanup_tty EXIT
  printf '\033[?25l'
  stty -echo 2>/dev/null || true
  while :; do
    [ "$first" -eq 0 ] && printf '\033[%dA' "$lines"
    first=0
    printf '\r\033[K%s%s%s\n' "$B" "$title" "$R"
    printf '\r\033[K%s up/down move, enter confirm, q quit%s\n' "$D" "$R"
    printf '\r\033[K\n'
    [ "$cur" -eq 0 ] && ptr0=">" || ptr0=" "
    [ "$cur" -eq 1 ] && ptr1=">" || ptr1=" "
    printf '\r\033[K %s %s\n' "$ptr0" "$a"
    printf '\r\033[K %s %s\n' "$ptr1" "$b"
    key="$(read_key)"
    case "$key" in
      UP|DOWN) cur=$(( 1 - cur )) ;;
      QUIT|EOF) cleanup_tty; trap - EXIT; echo; echo "cancelled"; exit 130 ;;
      ENTER) break ;;
    esac
  done
  cleanup_tty; trap - EXIT
  CHOICE=$cur
}

plain_multi() {
  local ans t
  echo "$MULTI_TITLE (comma-separated numbers, or 'all'):"
  echo "  1) ${LABELS[0]}"
  echo "  2) ${LABELS[1]}"
  echo "  3) ${LABELS[2]}"
  echo "  4) ${LABELS[3]}"
  while :; do
    printf '> '
    IFS= read -r ans || { echo; echo "cancelled"; exit 130; }
    ans="$(printf '%s' "$ans" | tr -d ' ' | tr 'A-Z' 'a-z')"
    SEL=(0 0 0 0)
    if [ "$ans" = "all" ]; then SEL=(1 1 1 1); break; fi
    IFS=',' read -r -a parts <<< "$ans"
    for t in "${parts[@]}"; do
      case "$t" in 1) SEL[0]=1 ;; 2) SEL[1]=1 ;; 3) SEL[2]=1 ;; 4) SEL[3]=1 ;; esac
    done
    any_selected && break
    echo "enter numbers 1-4, or all"
  done
}

plain_choice() {
  local title="$1" a="$2" b="$3" ans
  echo "$title"
  echo "  1) $a"
  echo "  2) $b"
  while :; do
    printf '> '
    IFS= read -r ans || { echo; echo "cancelled"; exit 130; }
    case "$ans" in 1) CHOICE=0; return ;; 2) CHOICE=1; return ;; esac
    echo "enter 1 or 2"
  done
}

choice() { if [ "$PLAIN" -eq 1 ]; then plain_choice "$@"; else menu_choice "$@"; fi; }

if [ "$UNINSTALL" -eq -1 ] && [ -z "$TOOLS" ] && { [ "$INTERACTIVE" -eq 1 ] || [ "$PLAIN_FLAG" -eq 1 ]; }; then
  choice "What do you want to do?" "Install czx" "Uninstall czx (removes everything it added)"
  UNINSTALL=$CHOICE
fi

if [ "$UNINSTALL" -eq 1 ]; then
  UARGS=()
  if [ -n "$TOOLS" ] || { [ "$INTERACTIVE" -eq 0 ] && [ "$PLAIN_FLAG" -eq 0 ]; }; then
    [ -n "$TOOLS" ] && UARGS+=(--tools "$TOOLS")
    [ "$PROJECT" -eq 1 ] && UARGS+=(--project)
    [ "$HERDR" -eq 1 ] && UARGS+=(--herdr)
    [ "$DRY" -eq 1 ] && UARGS+=(--dry-run)
    exec bash "$HERE/uninstall.sh" ${UARGS[@]+"${UARGS[@]}"}
  fi
  if [ "$PROJECT" -eq -1 ]; then
    choice "Where is czx installed?" "My home folder" "This project (current directory)"
    PROJECT=$CHOICE
  fi
  SC=(); [ "$PROJECT" -eq 1 ] && SC=(--project)
  FOUND_LIST="$(bash "$HERE/uninstall.sh" --list ${SC[@]+"${SC[@]}"})"
  if [ -z "$FOUND_LIST" ]; then echo "nothing to remove: czx was not found"; exit 0; fi
  SEL=(0 0 0 0)
  for i in 0 1 2 3; do
    if printf '%s\n' "$FOUND_LIST" | grep -q "^${IDS[$i]}:"; then SEL[$i]=1; LABELS[$i]="${LABELS[$i]} (found)"; fi
  done
  MULTI_TITLE="Remove czx from"
  if [ "$PLAIN" -eq 1 ]; then plain_multi; else menu_multi; fi
  if command -v herdr >/dev/null 2>&1 && [ "$HERDR" -eq -1 ] && { [ "${SEL[0]}" -eq 1 ] || [ "${SEL[1]}" -eq 1 ] || [ "${SEL[2]}" -eq 1 ]; }; then
    choice "herdr found. Also remove herdr integrations for the chosen tools? (they may predate czx)" "No (default)" "Yes, run herdr integration uninstall"
    HERDR=$CHOICE
  fi
  SELECTED_LIST=""
  for i in 0 1 2 3; do [ "${SEL[$i]}" -eq 1 ] && SELECTED_LIST="${SELECTED_LIST:+$SELECTED_LIST,}${IDS[$i]}"; done
  UARGS=(--tools "$SELECTED_LIST")
  [ "$PROJECT" -eq 1 ] && UARGS+=(--project)
  [ "${HERDR:-0}" -eq 1 ] && UARGS+=(--herdr)
  echo "${B}Will remove${R}:"
  bash "$HERE/uninstall.sh" --dry-run "${UARGS[@]}"
  echo
  [ "$DRY" -eq 1 ] && exit 0
  choice "Proceed?" "Remove" "Cancel"
  [ "$CHOICE" -eq 1 ] && { echo "cancelled"; exit 130; }
  exec bash "$HERE/uninstall.sh" "${UARGS[@]}"
fi

if [ -z "$TOOLS" ]; then
  if [ "$PLAIN" -eq 1 ]; then plain_multi; else menu_multi; fi
  if [ "$PROJECT" -eq -1 ]; then
    choice "Where to install?" "For me (home folder, every project)" "This project only (current directory)"
    PROJECT=$CHOICE
  fi
  if [ "$PROJECT" -eq 0 ] && [ "$REMINDER" -eq -1 ]; then
    REM_NAMES=("Claude Code" "opencode" "pi")
    REM_DESC=("a SessionStart hook in ~/.claude/settings.json" "an instructions entry in opencode.json" "a block in ~/.pi/agent/AGENTS.md")
    for i in 0 1 2; do
      [ "${SEL[$i]}" -eq 1 ] || continue
      choice "${REM_NAMES[$i]}: add the always-load reminder? Without it czx fires less often." \
        "Yes (recommended): ${REM_DESC[$i]}" \
        "No, install the skill only"
      REM[$i]=$(( 1 - CHOICE ))
    done
  fi
  if [ "${SEL[0]}" -eq 1 ] && [ "$PROJECT" -eq 0 ] && [ "$GUARD" -eq -1 ]; then
    choice "Claude Code: also block risky git commands (push, reset --hard, clean -f, branch -D, checkout ., restore .)?" \
      "No (default)" \
      "Yes, add a PreToolUse guardrail hook"
    GUARD=$CHOICE
  fi
  if command -v herdr >/dev/null 2>&1 && [ "$HERDR" -eq -1 ] && { [ "${SEL[0]}" -eq 1 ] || [ "${SEL[1]}" -eq 1 ] || [ "${SEL[2]}" -eq 1 ]; }; then
    choice "herdr found. Also run herdr integration install for the chosen tools? (session resume; pi and opencode also report state)" \
      "No (default)" \
      "Yes, run herdr integration install"
    HERDR=$CHOICE
  fi
fi
[ "$HERDR" -eq -1 ] && HERDR=0
[ "$GUARD" -eq -1 ] && GUARD=0
[ "$PROJECT" -eq -1 ] && PROJECT=0
for i in 0 1 2; do
  if [ "${REM[$i]}" -eq -1 ]; then if [ "$REMINDER" -eq -1 ]; then REM[$i]=1; else REM[$i]=$REMINDER; fi; fi
done

# ---------- plan ----------
SKIP_OPENCODE=0; SKIP_PI=0
if [ "${SEL[0]}" -eq 1 ] && [ "${SEL[1]}" -eq 1 ] && [ -z "${CLAUDE_HOME:-}" ] && [ -z "${OPENCODE_HOME:-}" ]; then SKIP_OPENCODE=1; fi
if [ "${SEL[3]}" -eq 1 ] && [ "${SEL[2]}" -eq 1 ]; then SKIP_PI=1; fi

CMDS=(); NAMES=(); SCRIPTS=()
add_cmd() { NAMES+=("$1"); SCRIPTS+=("$2"); shift 2; CMDS+=("$*"); }

if [ "${SEL[0]}" -eq 1 ]; then
  args=""; [ "$PROJECT" -eq 1 ] && args="--project"
  [ "$PROJECT" -eq 0 ] && [ "${REM[0]}" -eq 1 ] && args="--hook"
  [ "$PROJECT" -eq 0 ] && [ "$GUARD" -eq 1 ] && args="$args --guardrails"
  add_cmd "Claude Code" "$HERE/claude-code/install.sh" $args
fi
if [ "${SEL[1]}" -eq 1 ]; then
  args=""; [ "$PROJECT" -eq 1 ] && args="--project"
  [ "$PROJECT" -eq 0 ] && [ "${REM[1]}" -eq 1 ] && args="--apply"
  [ "$SKIP_OPENCODE" -eq 1 ] && args="$args --skip-skill"
  add_cmd "opencode" "$HERE/opencode/install.sh" $args
fi
if [ "${SEL[2]}" -eq 1 ]; then
  args=""; [ "$PROJECT" -eq 1 ] && args="--project"
  [ "$PROJECT" -eq 0 ] && [ "${REM[2]}" -eq 1 ] && args="--apply"
  [ "$SKIP_PI" -eq 1 ] && args="$args --skip-skill"
  add_cmd "pi" "$HERE/pi/install.sh" $args
fi
if [ "${SEL[3]}" -eq 1 ]; then
  args=""; [ "$PROJECT" -eq 1 ] && args="--project"
  add_cmd "Universal" "$HERE/universal/install.sh" $args
fi

HERDR_LIST=""
if [ "$HERDR" -eq 1 ]; then
  [ "${SEL[0]}" -eq 1 ] && HERDR_LIST="claude"
  [ "${SEL[1]}" -eq 1 ] && HERDR_LIST="${HERDR_LIST:+$HERDR_LIST,}opencode"
  [ "${SEL[2]}" -eq 1 ] && HERDR_LIST="${HERDR_LIST:+$HERDR_LIST,}pi"
  [ -n "$HERDR_LIST" ] && add_cmd "herdr integrations" "$HERE/herdr/install.sh" --tools "$HERDR_LIST"
fi

# ---------- run ----------
scope="home folder"; [ "$PROJECT" -eq 1 ] && scope="current directory ($PWD)"
echo "${B}Plan${R}: $scope"
i=0
while [ $i -lt ${#CMDS[@]} ]; do
  note=""
  case "${NAMES[$i]}" in
    "Claude Code") [ "$PROJECT" -eq 0 ] && [ "$GUARD" -eq 1 ] && note="  (+ git guardrails)" ;;
    opencode) [ "$SKIP_OPENCODE" -eq 1 ] && note="  (skill shared via ~/.claude/skills)" ;;
    pi) [ "$SKIP_PI" -eq 1 ] && note="  (skill shared via ~/.agents/skills)" ;;
  esac
  echo "  - ${NAMES[$i]}$note"
  i=$((i+1))
done
echo

if [ "$DRY" -eq 1 ]; then
  i=0
  while [ $i -lt ${#CMDS[@]} ]; do
    echo "would run: ${SCRIPTS[$i]} ${CMDS[$i]}"
    i=$((i+1))
  done
  echo "dry run, nothing changed"
  exit 0
fi

if [ -z "$TOOLS" ]; then
  if [ "$PLAIN" -eq 1 ]; then
    printf 'Proceed? [Y/n] '
    IFS= read -r ans || ans="n"
    case "$ans" in n|N|no|NO) echo "cancelled"; exit 130 ;; esac
  else
    choice "Proceed?" "Install" "Cancel"
    [ "$CHOICE" -eq 1 ] && { echo "cancelled"; exit 130; }
  fi
fi

FAIL=0
i=0
while [ $i -lt ${#CMDS[@]} ]; do
  echo "${B}== ${NAMES[$i]} ==${R}"
  if bash "${SCRIPTS[$i]}" ${CMDS[$i]}; then :; else echo "${NAMES[$i]} failed" >&2; FAIL=1; fi
  echo
  i=$((i+1))
done

if [ "$HERDR" -eq 0 ] && command -v herdr >/dev/null 2>&1; then
  echo "herdr detected. czx works inside herdr panes. For orchestration tips see herdr/README.md; for state tracking re-run with --herdr."
fi
if [ "$FAIL" -eq 0 ]; then echo "done"; else echo "finished with errors" >&2; exit 1; fi
