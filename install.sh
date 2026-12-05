#!/usr/bin/env bash
# czx installer. Run it and pick where to install: Claude Code, opencode, pi, Universal (any mix).
#   ./install.sh                         interactive menu (arrows, space, enter; left or b goes back; q quits)
#   ./install.sh --tools claude,pi       skip the menu (claude, opencode, pi, hermes, universal, all)
#   --project                            install into the current directory instead of your home
#   --reminder | --no-reminder           add or skip the "always load czx" reminder (default: add)
#   --guardrails                         Claude Code only: also block git push, reset --hard, clean -f, branch -D (off by default)
#   --uninstall                          remove everything czx added (menu if no --tools; add --project or --herdr as needed)
#   --herdr | --no-herdr                 also run `herdr integration install` for the chosen tools (asked only if herdr is on PATH)
#   --dry-run                            show what would run, change nothing
#   --verbose                            show every sub-installer's full output instead of one line each
#   --doctor                             check every czx install for problems (add --project for a project install)
#   --update                             refresh the skill in every place czx is already installed; config is untouched
#   --version                            print the version
#   --plain                              numbered prompts instead of the arrow-key menu (NO_COLOR and CZX_ASCII are honored)
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
IDS=(claude opencode pi hermes universal)
LABELS=("Claude Code" "opencode" "pi" "Hermes Agent" "Universal (~/.agents/skills, any tool)")
SHORT=("Claude Code" "opencode" "pi" "Hermes Agent" "Universal")
NOTES=("Skill for Claude Code, optional session reminder hook" "Skill for opencode, optional instructions entry" "Skill for pi, optional AGENTS.md block" "Skill in ~/.hermes/skills, optional SOUL.md block" "Skill in ~/.agents/skills, read by pi and other tools")
SEL=(0 0 0 0 0)
SEL_FOR=""
PLAIN_FLAG=0; TOOLS=""; PROJECT=-1; REMINDER=-1; REM=(-1 -1 -1 -1); GUARD=-1; HERDR=-1; UNINSTALL=-1; DRY=0; PLAIN=0; VERBOSE=0; DOCTOR=0; UPDATE=0
W_REM=(1 1 1 1); W_GUARD=0; W_HERDR=0
FOUND_BIN=(0 0 0 0 0); FOUND_INST=(0 0 0 0 0); FOUND_SKILL=(0 0 0 0 0)
TITLE=""; BODY=(); IT_LABEL=(); IT_NOTE=(); IT_ON=(); IT_KEY=(); N_ITEMS=0; CUR0=0; CHOICE=0; CURSTEP=""; W=80
CMDS=(); NAMES=(); SCRIPTS=(); PLAN_LINES=(); SKIP_OPENCODE=0; SKIP_PI=0; SKIP_HERMES=0; TMPD=""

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
    --verbose|-v) VERBOSE=1 ;;
    --plain) PLAIN=1; PLAIN_FLAG=1 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    --version|-V) echo "czx $(cat "$(dirname "$0")/VERSION" 2>/dev/null || echo unknown)"; exit 0 ;;
    --doctor) DOCTOR=1 ;;
    --update) UPDATE=1 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

[ -f "$HERE/skill/czx/SKILL.md" ] || { echo "skill source not found at $HERE/skill/czx" >&2; exit 1; }

PRE_PROJECT=$PROJECT; PRE_REMINDER=$REMINDER; PRE_GUARD=$GUARD; PRE_HERDR=$HERDR; PRE_UNINSTALL=$UNINSTALL

czx_remove() (

TOOLS=""; PROJECT=0; HERDR=0; LIST=0; DRY=0; DOCTOR=0
while [ $# -gt 0 ]; do
  case "$1" in
    --tools) [ $# -ge 2 ] || { echo "--tools needs a list" >&2; exit 2; }; TOOLS="$2"; shift ;;
    --project) PROJECT=1 ;;
    --herdr) HERDR=1 ;;
    --list) LIST=1 ;;
    --doctor) DOCTOR=1 ;;
    --dry-run) DRY=1 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
OC_HOME="${OPENCODE_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/opencode}"
PI_DIR="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"
HM_HOME="${HERMES_HOME:-$HOME/.hermes}"

if [ "$PROJECT" -eq 1 ]; then
  CL_SKILL="$PWD/.claude/skills/czx"
  OC_SKILL="$PWD/.opencode/skills/czx"
  PI_SKILL="$PWD/.pi/skills/czx"
  HM_SKILL="$PWD/.hermes/skills/czx"
  UNI_SKILL="$PWD/.agents/skills/czx"
else
  CL_SKILL="$CLAUDE_HOME/skills/czx"
  OC_SKILL="$OC_HOME/skills/czx"
  PI_SKILL="$PI_DIR/skills/czx"
  HM_SKILL="$HM_HOME/skills/czx"
  UNI_SKILL="$HOME/.agents/skills/czx"
fi
CL_SETTINGS="$CLAUDE_HOME/settings.json"
CL_HOOKS=("$CLAUDE_HOME/hooks/czx-session-start.sh" "$CLAUDE_HOME/hooks/czx-block-dangerous-git.sh")
OC_BOOT="$OC_HOME/czx-bootstrap.md"
OC_CFGS=("$OC_HOME/opencode.json" "$OC_HOME/opencode.jsonc")
HM_CTX=("$HM_HOME/SOUL.md")
PI_CTX=("$PI_DIR/AGENTS.override.md" "$PI_DIR/AGENTS.md" "$PI_DIR/AGENTS.MD" "$PI_DIR/CLAUDE.md" "$PI_DIR/CLAUDE.MD")

FOUND=()
rec() { FOUND+=("$1: $2"); }

detect() {
  local f
  [ -e "$CL_SKILL" ] && rec claude "skill $CL_SKILL"
  [ -e "$OC_SKILL" ] && rec opencode "skill $OC_SKILL"
  [ -e "$PI_SKILL" ] && rec pi "skill $PI_SKILL"
  [ -e "$HM_SKILL" ] && rec hermes "skill $HM_SKILL"
  [ -e "$UNI_SKILL" ] && rec universal "skill $UNI_SKILL"
  if [ "$PROJECT" -eq 0 ]; then
    for f in "${CL_HOOKS[@]}"; do [ -e "$f" ] && rec claude "hook script $f"; done
    [ -f "$CL_SETTINGS" ] && grep -q 'czx-session-start\|czx-block-dangerous-git' "$CL_SETTINGS" && rec claude "settings entry in $CL_SETTINGS"
    [ -e "$CL_SETTINGS.czx-backup" ] && rec claude "backup $CL_SETTINGS.czx-backup"
    [ -e "$OC_BOOT" ] && rec opencode "reminder file $OC_BOOT"
    for f in "${OC_CFGS[@]}"; do
      [ -f "$f" ] && grep -q 'czx-bootstrap' "$f" && rec opencode "instructions entry in $f"
      [ -e "$f.czx-backup" ] && rec opencode "backup $f.czx-backup"
    done
    for f in "${PI_CTX[@]}"; do
      [ -f "$f" ] && grep -q 'czx:start' "$f" && rec pi "reminder block in $f"
      [ -e "$f.czx-backup" ] && rec pi "backup $f.czx-backup"
    done
    for f in "${HM_CTX[@]}"; do
      [ -f "$f" ] && grep -q 'czx:start' "$f" && rec hermes "reminder block in $f"
      [ -e "$f.czx-backup" ] && rec hermes "backup $f.czx-backup"
    done
  fi
  return 0
}

tool_selected() { case ",$SELECTED," in *",$1,"*) return 0 ;; esac; return 1; }

has_tool_found() {
  local line
  for line in ${FOUND[@]+"${FOUND[@]}"}; do [ "${line%%:*}" = "$1" ] && return 0; done
  return 1
}

if [ "$DOCTOR" -eq 1 ]; then
  SRC="$HERE/skill/czx"
  NOK=0; NWARN=0; NERR=0
  d_ok() { echo "  ${G}${OK}${R} $*"; NOK=$((NOK+1)); }
  d_warn() { echo "  ${Y}!${R} $*"; NWARN=$((NWARN+1)); }
  d_err() { echo "  ${E}${BAD}${R} $*"; NERR=$((NERR+1)); }
  scope="your home folder"; [ "$PROJECT" -eq 1 ] && scope="this directory"
  echo "${B}czx doctor${R} ${D}$(cat "$HERE/VERSION" 2>/dev/null), $scope${R}"
  check_skill() {
    local label="$1" d="$2" n
    if [ ! -f "$d/SKILL.md" ]; then d_err "$label: $d has no SKILL.md"; return; fi
    grep -q '^name: czx$' "$d/SKILL.md" || d_err "$label: frontmatter name is not czx"
    n="$(awk '/^description:/{print length($0)-13}' "$d/SKILL.md")"
    if [ -z "$n" ] || [ "$n" -gt 1024 ]; then d_err "$label: description missing or over 1024 characters"; fi
    if [ ! -d "$d/branches" ] || [ ! -d "$d/references" ]; then d_err "$label: branches/ or references/ missing in $d"; return; fi
    if diff -rq "$SRC" "$d" >/dev/null 2>&1; then d_ok "$label: skill present and current"; else d_warn "$label: skill differs from this checkout, run ./install.sh --update"; fi
  }
  block_in() { local f; for f in "$@"; do [ -f "$f" ] && grep -q 'czx:start' "$f" && return 0; done; return 1; }
  any=0

  if [ -e "$CL_SKILL" ]; then
    any=1
    check_skill "Claude Code" "$CL_SKILL"
    if [ "$PROJECT" -eq 0 ]; then
      if [ -f "$CL_SETTINGS" ] && grep -q 'czx-session-start' "$CL_SETTINGS"; then
        if command -v jq >/dev/null 2>&1 && ! jq -e . "$CL_SETTINGS" >/dev/null 2>&1; then d_err "Claude Code: $CL_SETTINGS is not valid JSON"
        elif [ -x "${CL_HOOKS[0]}" ]; then d_ok "Claude Code: session reminder installed"
        else d_err "Claude Code: hook script ${CL_HOOKS[0]} is missing or not executable"; fi
      else d_warn "Claude Code: no session reminder, so czx fires less often"; fi
      if [ -f "$CL_SETTINGS" ] && grep -q 'czx-block-dangerous-git' "$CL_SETTINGS"; then
        if [ -x "${CL_HOOKS[1]}" ]; then d_ok "Claude Code: git guardrails installed"; else d_err "Claude Code: guardrail script ${CL_HOOKS[1]} is missing or not executable"; fi
      fi
    fi
  fi

  if [ -e "$OC_SKILL" ] || { [ "$PROJECT" -eq 0 ] && [ -e "$OC_BOOT" ]; }; then
    any=1
    if [ -e "$OC_SKILL" ]; then check_skill "opencode" "$OC_SKILL"; fi
    if [ "$PROJECT" -eq 0 ]; then
      if [ -e "$OC_BOOT" ]; then
        ref=0
        for f in "${OC_CFGS[@]}"; do [ -f "$f" ] && grep -q 'czx-bootstrap' "$f" && ref=1; done
        if [ "$ref" -eq 1 ]; then d_ok "opencode: reminder installed"; else d_err "opencode: $OC_BOOT exists but no config lists it"; fi
        if [ ! -e "$OC_SKILL" ] && [ ! -e "$CL_SKILL" ]; then d_err "opencode: reminder installed but no skill is in $OC_SKILL or $CL_SKILL"; fi
      else d_warn "opencode: no reminder, so czx fires less often"; fi
      if [ -e "$OC_SKILL" ] && [ -e "$CL_SKILL" ]; then d_warn "opencode: czx is in both $OC_SKILL and $CL_SKILL, which opencode reads, so it may be listed twice"; fi
    fi
  fi

  if [ -e "$PI_SKILL" ] || { [ "$PROJECT" -eq 0 ] && block_in "${PI_CTX[@]}"; }; then
    any=1
    if [ -e "$PI_SKILL" ]; then check_skill "pi" "$PI_SKILL"; fi
    if [ "$PROJECT" -eq 0 ]; then
      if block_in "${PI_CTX[@]}"; then d_ok "pi: reminder installed"; else d_warn "pi: no reminder, so czx fires less often"; fi
      if block_in "${PI_CTX[@]}" && [ ! -e "$PI_SKILL" ] && [ ! -e "$UNI_SKILL" ]; then d_err "pi: reminder installed but no skill is in $PI_SKILL or $UNI_SKILL"; fi
      if [ -e "$PI_SKILL" ] && [ -e "$UNI_SKILL" ]; then d_warn "pi: czx is in both $PI_SKILL and $UNI_SKILL, which pi reads, so it may be listed twice"; fi
    fi
  fi

  if [ -e "$HM_SKILL" ] || { [ "$PROJECT" -eq 0 ] && block_in "${HM_CTX[@]}"; }; then
    any=1
    if [ -e "$HM_SKILL" ]; then check_skill "Hermes" "$HM_SKILL"; fi
    if [ "$PROJECT" -eq 0 ]; then
      if block_in "${HM_CTX[@]}"; then d_ok "Hermes: reminder installed"
      elif [ ! -f "${HM_CTX[0]}" ]; then d_warn "Hermes: no reminder and ${HM_CTX[0]} does not exist yet. Run hermes once, then re-run the installer with the reminder on"
      else d_warn "Hermes: no reminder, so czx fires less often"; fi
      if [ -e "$HM_SKILL" ] && [ -e "$UNI_SKILL" ] && [ -f "$HM_HOME/config.yaml" ] && grep -q '\.agents/skills' "$HM_HOME/config.yaml"; then d_warn "Hermes: czx is in $HM_SKILL and in $UNI_SKILL, which config.yaml lists, so one copy is hidden"; fi
    else
      d_warn "Hermes: project skills load only after 'hermes skills trust' in this repo"
    fi
  fi

  if [ -e "$UNI_SKILL" ]; then any=1; check_skill "Universal" "$UNI_SKILL"; fi

  if [ "$any" -eq 0 ]; then echo "  czx is not installed in $scope. Run ./install.sh"; exit 0; fi
  if ! command -v jq >/dev/null 2>&1; then d_warn "jq not found: the Claude Code and opencode installers need it to edit config files"; fi
  echo
  echo "$NOK ok, $NWARN warnings, $NERR problems"
  [ "$NERR" -eq 0 ]
  exit $?
fi

detect
if [ "$LIST" -eq 1 ]; then
  for line in ${FOUND[@]+"${FOUND[@]}"}; do echo "$line"; done
  exit 0
fi

if [ -z "$TOOLS" ]; then
  SELECTED=""
  for t in claude opencode pi hermes universal; do has_tool_found "$t" && SELECTED="${SELECTED:+$SELECTED,}$t"; done
elif [ "$TOOLS" = "all" ]; then
  SELECTED="claude,opencode,pi,hermes,universal"
else
  SELECTED=""
  IFS=',' read -r -a req <<< "$TOOLS"
  for t in "${req[@]}"; do
    t="$(printf '%s' "$t" | tr 'A-Z' 'a-z' | tr -d ' ')"
    [ "$t" = "claude-code" ] && t="claude"
    case "$t" in claude|opencode|pi|hermes|universal) SELECTED="${SELECTED:+$SELECTED,}$t" ;; *) echo "unknown tool: $t (use claude, opencode, pi, hermes, universal, all)" >&2; exit 2 ;; esac
  done
fi

if [ -z "$SELECTED" ]; then
  echo "nothing to remove: czx was not found in $([ "$PROJECT" -eq 1 ] && echo "this directory" || echo "your home folder")"
  exit 0
fi

FAIL=0
say_rm() { if [ "$DRY" -eq 1 ]; then echo "would remove: $1"; else echo "removed: $1"; fi; }
rm_path() { [ -e "$1" ] || [ -L "$1" ] || return 0; if [ "$DRY" -eq 0 ]; then rm -rf "$1"; fi; say_rm "$1"; }
rmdir_empty() { [ "$DRY" -eq 1 ] && return 0; [ -d "$1" ] && rmdir "$1" 2>/dev/null && echo "removed empty folder: $1"; return 0; }
need_jq() { command -v jq >/dev/null || { echo "jq is required to edit $1. Remove the czx entries by hand." >&2; FAIL=1; return 1; }; }
edit_json() {
  local f="$1" filter="$2" tmp
  need_jq "$f" || return 0
  jq -e . "$f" >/dev/null 2>&1 || { echo "$f is not plain JSON (comments or trailing commas?). Remove the czx entries by hand." >&2; FAIL=1; return 0; }
  tmp="$(mktemp)"
  jq "$filter" "$f" > "$tmp"
  if ! jq -e . "$tmp" >/dev/null 2>&1; then rm -f "$tmp"; echo "could not edit $f safely" >&2; FAIL=1; return 0; fi
  if [ "$DRY" -eq 1 ]; then rm -f "$tmp"; echo "would edit: $f"; return 0; fi
  if jq -e '. == {} or . == {"$schema":"https://opencode.ai/config.json"}' "$tmp" >/dev/null; then
    rm -f "$tmp" "$f"; echo "removed (nothing left in it): $f"
  elif [ -f "$f.czx-backup" ] && [ "$(jq -S . "$f.czx-backup" 2>/dev/null)" = "$(jq -S . "$tmp")" ]; then
    cat "$f.czx-backup" > "$f"; rm -f "$tmp"; echo "restored original: $f"
  else
    cat "$tmp" > "$f"; rm -f "$tmp"; echo "edited: $f"
  fi
}

CLAUDE_FILTER='
def strip($ev; $pat):
  if (.hooks[$ev]? // null) == null then .
  else .hooks[$ev] |= ((. // []) | map(.hooks |= ((. // []) | map(select(((.command // "") | contains($pat)) | not)))) | map(select((.hooks | length) > 0)))
       | if (.hooks[$ev] | length) == 0 then del(.hooks[$ev]) else . end
  end;
strip("SessionStart"; "czx-session-start") | strip("PreToolUse"; "czx-block-dangerous-git")
| if ((.hooks // {}) | length) == 0 then del(.hooks) else . end'

OC_FILTER='
if has("instructions") then
  .instructions |= ((. // []) | map(select((tostring | endswith("czx-bootstrap.md")) | not)))
  | if (.instructions | length) == 0 then del(.instructions) else . end
else . end'

strip_pi_block() {
  local f="$1" tmp
  tmp="$(mktemp)"
  awk '/<!-- czx:start -->/{skip=1} skip!=1{print} /<!-- czx:end -->/{skip=0}' "$f" \
    | awk '{a[NR]=$0} END{n=NR; while(n>0 && a[n] ~ /^[[:space:]]*$/) n--; for(i=1;i<=n;i++) print a[i]}' > "$tmp"
  if [ "$DRY" -eq 1 ]; then rm -f "$tmp"; echo "would edit: $f"; return 0; fi
  if [ -s "$tmp" ]; then cat "$tmp" > "$f"; rm -f "$tmp"; echo "edited: $f"; else rm -f "$tmp" "$f"; echo "removed (nothing left in it): $f"; fi
}

if tool_selected claude; then
  rm_path "$CL_SKILL"
  if [ "$PROJECT" -eq 0 ]; then
    for f in "${CL_HOOKS[@]}"; do rm_path "$f"; done
    if [ -f "$CL_SETTINGS" ] && grep -q 'czx-session-start\|czx-block-dangerous-git' "$CL_SETTINGS"; then edit_json "$CL_SETTINGS" "$CLAUDE_FILTER"; fi
    rm_path "$CL_SETTINGS.czx-backup"
    rmdir_empty "$CLAUDE_HOME/hooks"
    rmdir_empty "$CLAUDE_HOME/skills"
    rmdir_empty "$CLAUDE_HOME"
  else
    rmdir_empty "$PWD/.claude/skills"; rmdir_empty "$PWD/.claude"
  fi
fi

if tool_selected opencode; then
  rm_path "$OC_SKILL"
  if [ "$PROJECT" -eq 0 ]; then
    rm_path "$OC_BOOT"
    for f in "${OC_CFGS[@]}"; do
      if [ -f "$f" ] && grep -q 'czx-bootstrap' "$f"; then edit_json "$f" "$OC_FILTER"; fi
      rm_path "$f.czx-backup"
    done
    rmdir_empty "$OC_HOME/skills"
    rmdir_empty "$OC_HOME"
    [ "$OC_HOME" = "$HOME/.config/opencode" ] && rmdir_empty "$HOME/.config"
  else
    rmdir_empty "$PWD/.opencode/skills"; rmdir_empty "$PWD/.opencode"
  fi
fi

if tool_selected pi; then
  rm_path "$PI_SKILL"
  if [ "$PROJECT" -eq 0 ]; then
    for f in "${PI_CTX[@]}"; do
      if [ -f "$f" ] && grep -q 'czx:start' "$f"; then strip_pi_block "$f"; fi
      rm_path "$f.czx-backup"
    done
    rmdir_empty "$PI_DIR/skills"
    rmdir_empty "$PI_DIR"
    [ "$PI_DIR" = "$HOME/.pi/agent" ] && rmdir_empty "$HOME/.pi"
  else
    rmdir_empty "$PWD/.pi/skills"; rmdir_empty "$PWD/.pi"
  fi
fi

if tool_selected hermes; then
  rm_path "$HM_SKILL"
  if [ "$PROJECT" -eq 0 ]; then
    for f in "${HM_CTX[@]}"; do
      if [ -f "$f" ] && grep -q 'czx:start' "$f"; then strip_pi_block "$f"; fi
      rm_path "$f.czx-backup"
    done
    rmdir_empty "$HM_HOME/skills"
    rmdir_empty "$HM_HOME"
  else
    rmdir_empty "$PWD/.hermes/skills"; rmdir_empty "$PWD/.hermes"
  fi
fi

if tool_selected universal; then
  rm_path "$UNI_SKILL"
  if [ "$PROJECT" -eq 1 ]; then rmdir_empty "$PWD/.agents/skills"; rmdir_empty "$PWD/.agents"
  else rmdir_empty "$HOME/.agents/skills"; rmdir_empty "$HOME/.agents"; fi
fi

if [ "$HERDR" -eq 1 ]; then
  if command -v herdr >/dev/null 2>&1; then
    for t in claude opencode pi; do
      tool_selected "$t" || continue
      if [ "$DRY" -eq 1 ]; then echo "would run: herdr integration uninstall $t"
      elif herdr integration uninstall "$t"; then echo "herdr integration removed: $t"
      else echo "herdr integration uninstall $t failed" >&2; FAIL=1; fi
    done
  else
    echo "herdr is not on PATH, so its integrations were left alone" >&2
  fi
fi

if [ "$DRY" -eq 1 ]; then echo "dry run, nothing removed"; exit 0; fi

if tool_selected claude && ! tool_selected opencode && [ -e "$OC_BOOT" ] && [ "$PROJECT" -eq 0 ]; then
  echo "note: opencode's reminder is still installed and may have relied on the skill in ~/.claude/skills. Include opencode to remove it too."
fi
if tool_selected universal && ! tool_selected pi && [ "$PROJECT" -eq 0 ] && has_tool_found pi; then
  echo "note: pi still has a reminder and may have relied on the skill in ~/.agents/skills. Include pi to remove it too."
fi

FOUND=()
detect
LEFT=()
for line in ${FOUND[@]+"${FOUND[@]}"}; do tool_selected "${line%%:*}" && LEFT+=("$line"); done
if [ ${#LEFT[@]} -eq 0 ] && [ "$FAIL" -eq 0 ]; then
  echo "clean: no czx files, config entries, or backups remain for $SELECTED"
else
  echo "leftovers:" >&2
  for line in ${LEFT[@]+"${LEFT[@]}"}; do echo "  $line" >&2; done
  exit 1
fi
)

idx_of() { local i; for i in 0 1 2 3 4; do [ "${IDS[$i]}" = "$1" ] && { echo "$i"; return 0; }; done; return 1; }

set_tools() {
  local list="$1" t i
  if [ "$list" = "all" ]; then SEL=(1 1 1 1 1); return; fi
  IFS=',' read -r -a arr <<< "$list"
  for t in "${arr[@]}"; do
    t="$(printf '%s' "$t" | tr 'A-Z' 'a-z' | tr -d ' ')"
    [ "$t" = "claude-code" ] && t="claude"
    i="$(idx_of "$t")" || { echo "unknown tool: $t (use claude, opencode, pi, hermes, universal, all)" >&2; exit 2; }
    SEL[$i]=1
  done
}

any_selected() { local i; for i in 0 1 2 3 4; do [ "${SEL[$i]}" -eq 1 ] && return 0; done; return 1; }

INTERACTIVE=1
{ [ -t 0 ] && [ -t 1 ]; } || INTERACTIVE=0
[ "${TERM:-dumb}" = "dumb" ] && PLAIN=1

ASK=0
if [ -z "$TOOLS" ] && [ "$UPDATE" -eq 0 ] && [ "$DOCTOR" -eq 0 ] && { [ "$INTERACTIVE" -eq 1 ] || [ "$PLAIN_FLAG" -eq 1 ]; }; then ASK=1; fi

if [ -n "$TOOLS" ]; then
  set_tools "$TOOLS"
  [ "$PROJECT" -eq -1 ] && PROJECT=0
  [ "$GUARD" -eq -1 ] && GUARD=0
  [ "$HERDR" -eq -1 ] && HERDR=0
elif [ "$ASK" -eq 0 ] && [ "$UNINSTALL" -ne 1 ] && [ "$UPDATE" -eq 0 ] && [ "$DOCTOR" -eq 0 ]; then
  echo "not a terminal and no --tools given. Example: ./install.sh --tools claude,opencode" >&2
  exit 2
fi

if [ "$UNINSTALL" -eq 1 ] && [ "$ASK" -eq 0 ]; then
  UARGS=()
  [ -n "$TOOLS" ] && UARGS+=(--tools "$TOOLS")
  [ "$PROJECT" -eq 1 ] && UARGS+=(--project)
  [ "$HERDR" -eq 1 ] && UARGS+=(--herdr)
  [ "$DRY" -eq 1 ] && UARGS+=(--dry-run)
  czx_remove ${UARGS[@]+"${UARGS[@]}"}
  exit 0
fi

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != "dumb" ]; then
  B=$'\033[1m'; D=$'\033[2m'; G=$'\033[32m'; C=$'\033[36m'; Y=$'\033[33m'; E=$'\033[31m'; R=$'\033[0m'
else
  B=""; D=""; G=""; C=""; Y=""; E=""; R=""
fi

UTF=0
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) UTF=1 ;; esac
[ -n "${CZX_ASCII:-}" ] && UTF=0
if [ "$UTF" -eq 1 ]; then
  OK="✓"; BAD="✗"; PTR="❯"; SEP="›"; DOT="·"; ELL="…"; ARROW="→"; UPDN="↑↓"; LEFT="←"; BUL="•"
else
  OK="+"; BAD="x"; PTR=">"; SEP=">"; DOT="-"; ELL="..."; ARROW="->"; UPDN="up/down"; LEFT="left"; BUL="-"
fi

show_cursor() { [ -t 1 ] && printf '\033[?25h'; [ -t 0 ] && stty echo 2>/dev/null; return 0; }
cleanup_all() { show_cursor; [ -n "$TMPD" ] && rm -rf "$TMPD"; return 0; }
trap cleanup_all EXIT
trap 'show_cursor; echo; echo "cancelled"; exit 130' INT TERM

if [ "$DOCTOR" -eq 1 ]; then
  DARGS=(--doctor)
  [ "$PROJECT" -eq 1 ] && DARGS+=(--project)
  czx_remove "${DARGS[@]}"
  exit 0
fi

fit() {
  local s="$1" r="${2:-2}" w
  w=$(( W - r ))
  if [ "$w" -lt 20 ]; then w=20; fi
  if [ "${#s}" -gt "$w" ]; then printf '%s%s' "${s:0:$((w - ${#ELL}))}" "$ELL"; else printf '%s' "$s"; fi
}

herdr_here() { command -v herdr >/dev/null 2>&1; }

options_possible() {
  if [ "$UNINSTALL" -eq 1 ]; then
    [ "$PRE_HERDR" -eq -1 ] && herdr_here
    return
  fi
  { [ "$PRE_REMINDER" -eq -1 ] && [ "$PROJECT" -ne 1 ]; } && return 0
  { [ "$PRE_GUARD" -eq -1 ] && [ "$PROJECT" -ne 1 ]; } && return 0
  { [ "$PRE_HERDR" -eq -1 ] && herdr_here; } && return 0
  return 1
}

crumb() {
  local out="${B}czx${R}" n lab
  for n in scope tools options review; do
    case "$n" in
      scope) [ "$PRE_PROJECT" -eq -1 ] || continue; lab="Scope" ;;
      tools) lab="Tools" ;;
      options) options_possible || continue; lab="Options" ;;
      review) lab="Review" ;;
    esac
    if [ "$n" = "$CURSTEP" ]; then out="$out  $SEP ${C}${B}${lab}${R}"; else out="$out  $SEP ${D}${lab}${R}"; fi
  done
  printf '%s' "$out"
}

read_key() {
  local k rest
  IFS= read -rsn1 k || { echo EOF; return; }
  if [ "$k" = $'\033' ]; then
    rest=""
    IFS= read -rsn2 -t 1 rest || true
    case "$rest" in
      '[A') echo UP ;; '[B') echo DOWN ;; '[D') echo BACK ;; *) echo OTHER ;;
    esac
    return
  fi
  case "$k" in
    ' ') echo SPACE ;;
    '') echo ENTER ;;
    $'\177'|$'\b'|b|B|h) echo BACK ;;
    q|Q) echo QUIT ;;
    a|A) echo ALL ;;
    n|N) echo NONE ;;
    k) echo UP ;;
    j) echo DOWN ;;
    [1-9]) echo "N$k" ;;
    *) echo OTHER ;;
  esac
}

draw_block() {
  local kind="$1" cur="$2" msg="$3" n=${#IT_LABEL[@]} i mark ptr l lab hint
  W="$(tput cols 2>/dev/null || echo 80)"; case "$W" in ''|*[!0-9]*) W=80 ;; esac
  printf '\r\033[K%s\n' "$(crumb)"
  printf '\r\033[K\n'
  printf '\r\033[K%s%s%s\n' "$B" "$(fit "$TITLE")" "$R"
  for l in ${BODY[@]+"${BODY[@]}"}; do printf '\r\033[K%s\n' "$(fit "$l")"; done
  printf '\r\033[K\n'
  i=0
  while [ "$i" -lt "$n" ]; do
    mark=""
    if [ "$kind" = multi ]; then
      if [ "${IT_ON[$i]}" -eq 1 ]; then mark="${G}[x]${R} "; else mark="[ ] "; fi
    fi
    lab="$(fit "${IT_LABEL[$i]}" 9)"
    if [ "$i" -eq "$cur" ]; then
      printf '\r\033[K %s%s%s %s%s%s%s\n' "$C" "$PTR" "$R" "$mark" "$B" "$lab" "$R"
    else
      printf '\r\033[K   %s%s\n' "$mark" "$lab"
    fi
    i=$((i+1))
  done
  if [ -n "$msg" ]; then
    printf '\r\033[K  %s%s%s\n' "$Y" "$msg" "$R"
  else
    printf '\r\033[K  %s%s%s\n' "$D" "$(fit "${IT_NOTE[$cur]:-}")" "$R"
  fi
  if [ "$kind" = multi ]; then
    hint="$UPDN move $DOT space toggle $DOT a all $DOT n none $DOT enter next $DOT $LEFT back $DOT q quit"
  else
    hint="$UPDN move $DOT 1-9 pick $DOT enter select $DOT $LEFT back $DOT q quit"
  fi
  printf '\r\033[K%s%s%s\n' "$D" "$(fit "$hint")" "$R"
}

ui_end() { printf '\033[%dA\033[J' "$1"; show_cursor; }
ui_cancel() { ui_end "$1"; echo "cancelled"; exit 130; }
ui_begin() { printf '\033[?25l'; stty -echo 2>/dev/null || true; }

plain_head() {
  local l
  printf '\n%s\n%s\n' "$(crumb)" "$TITLE"
  for l in ${BODY[@]+"${BODY[@]}"}; do echo "  $l"; done
}

plain_single() {
  local n=${#IT_LABEL[@]} i ans
  plain_head
  i=0
  while [ "$i" -lt "$n" ]; do echo "  $((i+1))) ${IT_LABEL[$i]}"; i=$((i+1)); done
  while :; do
    printf '> '
    IFS= read -r ans || { echo; echo "cancelled"; exit 130; }
    ans="$(printf '%s' "$ans" | tr -d ' ' | tr 'A-Z' 'a-z')"
    case "$ans" in
      '') CHOICE=$CUR0; return 0 ;;
      b) return 3 ;;
      q) echo "cancelled"; exit 130 ;;
      *[!0-9]*) ;;
      *) if [ "$ans" -ge 1 ] && [ "$ans" -le "$n" ]; then CHOICE=$((ans-1)); return 0; fi ;;
    esac
    echo "enter 1-$n (b back, q quit)"
  done
}

plain_multi() {
  local min="$1" n=${#IT_LABEL[@]} i ans t any new
  plain_head
  i=0
  while [ "$i" -lt "$n" ]; do
    if [ "${IT_ON[$i]}" -eq 1 ]; then echo "  $((i+1))) [x] ${IT_LABEL[$i]}"; else echo "  $((i+1))) [ ] ${IT_LABEL[$i]}"; fi
    i=$((i+1))
  done
  echo "  numbers to choose (1,3), all, none, Enter keeps the [x] ones, b back, q quit"
  while :; do
    printf '> '
    IFS= read -r ans || { echo; echo "cancelled"; exit 130; }
    ans="$(printf '%s' "$ans" | tr -d ' ' | tr 'A-Z' 'a-z')"
    case "$ans" in
      '')
        any=0; i=0
        while [ "$i" -lt "$n" ]; do [ "${IT_ON[$i]}" -eq 1 ] && any=1; i=$((i+1)); done
        if [ "$any" -eq 0 ] && [ "$min" -gt 0 ]; then echo "pick at least one"; continue; fi
        return 0 ;;
      b) return 3 ;;
      q) echo "cancelled"; exit 130 ;;
      all) i=0; while [ "$i" -lt "$n" ]; do IT_ON[$i]=1; i=$((i+1)); done; return 0 ;;
      none)
        if [ "$min" -gt 0 ]; then echo "pick at least one"; continue; fi
        i=0; while [ "$i" -lt "$n" ]; do IT_ON[$i]=0; i=$((i+1)); done; return 0 ;;
    esac
    new=(); i=0
    while [ "$i" -lt "$n" ]; do new+=(0); i=$((i+1)); done
    any=0
    IFS=',' read -r -a parts <<< "$ans"
    for t in "${parts[@]}"; do
      case "$t" in
        ''|*[!0-9]*) ;;
        *) if [ "$t" -ge 1 ] && [ "$t" -le "$n" ]; then new[$((t-1))]=1; any=1; fi ;;
      esac
    done
    if [ "$any" -eq 0 ]; then echo "enter numbers 1-$n, all, or b"; continue; fi
    i=0; while [ "$i" -lt "$n" ]; do IT_ON[$i]=${new[$i]}; i=$((i+1)); done
    return 0
  done
}

ui_single() {
  local n=${#IT_LABEL[@]} cur=$CUR0 key i lines first=1
  if [ "$PLAIN" -eq 1 ]; then plain_single; return; fi
  lines=$(( 6 + ${#BODY[@]} + n ))
  ui_begin
  while :; do
    [ "$first" -eq 0 ] && printf '\033[%dA' "$lines"
    first=0
    draw_block single "$cur" ""
    key="$(read_key)"
    case "$key" in
      UP) cur=$(( (cur + n - 1) % n )) ;;
      DOWN) cur=$(( (cur + 1) % n )) ;;
      N[1-9]) i=$(( ${key#N} - 1 )); if [ "$i" -lt "$n" ]; then cur=$i; break; fi ;;
      ENTER) break ;;
      BACK) ui_end "$lines"; return 3 ;;
      QUIT|EOF) ui_cancel "$lines" ;;
    esac
  done
  ui_end "$lines"
  CHOICE=$cur
}

ui_multi() {
  local min="$1" n=${#IT_LABEL[@]} cur=$CUR0 key i lines first=1 msg="" any
  if [ "$PLAIN" -eq 1 ]; then plain_multi "$min"; return; fi
  lines=$(( 6 + ${#BODY[@]} + n ))
  ui_begin
  while :; do
    [ "$first" -eq 0 ] && printf '\033[%dA' "$lines"
    first=0
    draw_block multi "$cur" "$msg"
    msg=""
    key="$(read_key)"
    case "$key" in
      UP) cur=$(( (cur + n - 1) % n )) ;;
      DOWN) cur=$(( (cur + 1) % n )) ;;
      SPACE) IT_ON[$cur]=$(( 1 - IT_ON[$cur] )) ;;
      N[1-9]) i=$(( ${key#N} - 1 )); if [ "$i" -lt "$n" ]; then cur=$i; IT_ON[$i]=$(( 1 - IT_ON[$i] )); fi ;;
      ALL) i=0; while [ "$i" -lt "$n" ]; do IT_ON[$i]=1; i=$((i+1)); done ;;
      NONE) i=0; while [ "$i" -lt "$n" ]; do IT_ON[$i]=0; i=$((i+1)); done ;;
      BACK) ui_end "$lines"; return 3 ;;
      QUIT|EOF) ui_cancel "$lines" ;;
      ENTER)
        any=0; i=0
        while [ "$i" -lt "$n" ]; do [ "${IT_ON[$i]}" -eq 1 ] && any=1; i=$((i+1)); done
        if [ "$any" -eq 0 ] && [ "$min" -gt 0 ]; then msg="pick at least one"; else break; fi ;;
    esac
  done
  ui_end "$lines"
}

detect() {
  local i out sc=()
  FOUND_BIN=(0 0 0 0 0); FOUND_INST=(0 0 0 0 0); FOUND_SKILL=(0 0 0 0 0)
  command -v claude >/dev/null 2>&1 && FOUND_BIN[0]=1
  command -v opencode >/dev/null 2>&1 && FOUND_BIN[1]=1
  command -v pi >/dev/null 2>&1 && FOUND_BIN[2]=1
  command -v hermes >/dev/null 2>&1 && FOUND_BIN[3]=1
  [ "$PROJECT" -eq 1 ] && sc=(--project)
  out="$(czx_remove --list ${sc[@]+"${sc[@]}"} 2>/dev/null || true)"
  for i in 0 1 2 3 4; do
    case $'\n'"$out" in *$'\n'"${IDS[$i]}:"*) FOUND_INST[$i]=1 ;; esac
    case $'\n'"$out" in *$'\n'"${IDS[$i]}: skill "*) FOUND_SKILL[$i]=1 ;; esac
  done
}

finalize() {
  local i
  for i in 0 1 2 3; do
    if [ "$PRE_REMINDER" -ne -1 ]; then REM[$i]=$PRE_REMINDER; else REM[$i]=${W_REM[$i]}; fi
  done
  if [ "$PRE_GUARD" -ne -1 ]; then GUARD=$PRE_GUARD; else GUARD=$W_GUARD; fi
  if [ "$PRE_HERDR" -ne -1 ]; then HERDR=$PRE_HERDR; else HERDR=$W_HERDR; fi
  [ "$PROJECT" -eq -1 ] && PROJECT=0
  return 0
}

build_items() {
  local i
  IT_LABEL=(); IT_NOTE=(); IT_ON=(); IT_KEY=(); N_ITEMS=0
  if [ "$UNINSTALL" -ne 1 ]; then
    if [ "$PRE_REMINDER" -eq -1 ] && [ "$PROJECT" -ne 1 ]; then
      local rn=("Claude Code" "opencode" "pi" "Hermes Agent")
      local rd=("SessionStart hook in ~/.claude/settings.json" "instructions entry in opencode.json" "block in ~/.pi/agent/AGENTS.md" "block in ~/.hermes/SOUL.md")
      for i in 0 1 2 3; do
        [ "${SEL[$i]}" -eq 1 ] || continue
        IT_LABEL+=("${rn[$i]}: always-load reminder (recommended)")
        IT_NOTE+=("${rd[$i]}. Without it czx fires less often.")
        IT_ON+=("${W_REM[$i]}"); IT_KEY+=("rem$i")
      done
    fi
    if [ "$PRE_GUARD" -eq -1 ] && [ "$PROJECT" -ne 1 ] && [ "${SEL[0]}" -eq 1 ]; then
      IT_LABEL+=("Claude Code: block risky git commands")
      IT_NOTE+=("PreToolUse hook that refuses push, reset --hard, clean -f, branch -D, checkout ., restore .")
      IT_ON+=("$W_GUARD"); IT_KEY+=("guard")
    fi
    if [ "$PRE_HERDR" -eq -1 ] && herdr_here && { [ "${SEL[0]}" -eq 1 ] || [ "${SEL[1]}" -eq 1 ] || [ "${SEL[2]}" -eq 1 ]; }; then
      IT_LABEL+=("herdr: install integrations for the chosen tools")
      IT_NOTE+=("herdr found on PATH. Session resume; pi and opencode also report their state.")
      IT_ON+=("$W_HERDR"); IT_KEY+=("herdr")
    fi
  else
    if [ "$PRE_HERDR" -eq -1 ] && herdr_here && { [ "${SEL[0]}" -eq 1 ] || [ "${SEL[1]}" -eq 1 ] || [ "${SEL[2]}" -eq 1 ]; }; then
      IT_LABEL+=("herdr: also remove integrations for the chosen tools")
      IT_NOTE+=("They may predate czx, so this is off by default.")
      IT_ON+=("$W_HERDR"); IT_KEY+=("herdr")
    fi
  fi
  N_ITEMS=${#IT_LABEL[@]}
}

applicable() {
  case "$1" in
    mode) [ "$PRE_UNINSTALL" -eq -1 ] ;;
    scope) [ "$PRE_PROJECT" -eq -1 ] ;;
    tools) return 0 ;;
    options) build_items; [ "$N_ITEMS" -gt 0 ] ;;
    review) return 0 ;;
  esac
}

screen_mode() {
  CURSTEP="mode"; TITLE="What do you want to do?"; BODY=()
  IT_LABEL=("Install czx" "Uninstall czx")
  IT_NOTE=("Adds the skill and, if you want, the always-load reminder for the tools you pick" "Removes everything czx added and checks that nothing is left behind")
  CUR0=0; [ "$UNINSTALL" -eq 1 ] && CUR0=1
  local rc=0
  ui_single || rc=$?
  [ "$rc" -eq 0 ] && UNINSTALL=$CHOICE
  return $rc
}

screen_scope() {
  CURSTEP="scope"; BODY=()
  if [ "$UNINSTALL" -eq 1 ]; then TITLE="Where is czx installed?"; else TITLE="Where should czx go?"; fi
  IT_LABEL=("For me (home folder, every project)" "This project only (current directory)")
  IT_NOTE=("Under your home folder, so it works in every project" "Into $PWD only")
  CUR0=0; [ "$PROJECT" -eq 1 ] && CUR0=1
  local rc=0
  ui_single || rc=$?
  [ "$rc" -eq 0 ] && PROJECT=$CHOICE
  return $rc
}

screen_tools() {
  CURSTEP="tools"; BODY=()
  local i tag rc=0
  detect
  if [ "$UNINSTALL" -eq 1 ]; then
    if [ "${FOUND_INST[0]}${FOUND_INST[1]}${FOUND_INST[2]}${FOUND_INST[3]}${FOUND_INST[4]}" = "00000" ]; then
      echo "nothing to remove: czx was not found"; exit 0
    fi
    TITLE="Remove czx from"
  else
    TITLE="Install czx for"
  fi
  if [ "$SEL_FOR" != "$UNINSTALL:$PROJECT" ]; then
    SEL=(0 0 0 0 0)
    for i in 0 1 2 3 4; do
      if [ "$UNINSTALL" -eq 1 ]; then SEL[$i]=${FOUND_INST[$i]}; else SEL[$i]=${FOUND_BIN[$i]}; fi
    done
    SEL_FOR="$UNINSTALL:$PROJECT"
  fi
  IT_LABEL=(); IT_NOTE=(); IT_ON=()
  for i in 0 1 2 3 4; do
    tag=""
    if [ "$UNINSTALL" -eq 1 ]; then
      [ "${FOUND_INST[$i]}" -eq 1 ] && tag="found"
    else
      [ "${FOUND_BIN[$i]}" -eq 1 ] && tag="on PATH"
      [ "${FOUND_INST[$i]}" -eq 1 ] && tag="${tag:+$tag, }czx installed, will update"
    fi
    IT_LABEL+=("${LABELS[$i]}${tag:+  ($tag)}")
    IT_NOTE+=("${NOTES[$i]}")
    IT_ON+=("${SEL[$i]}")
  done
  CUR0=0
  ui_multi 1 || rc=$?
  if [ "$rc" -eq 0 ]; then for i in 0 1 2 3 4; do SEL[$i]=${IT_ON[$i]}; done; fi
  return $rc
}

screen_options() {
  CURSTEP="options"; BODY=()
  build_items
  local i rc=0
  if [ "$UNINSTALL" -eq 1 ]; then TITLE="Extras"; else TITLE="Extras (all optional, safe to just press enter)"; fi
  CUR0=0
  ui_multi 0 || rc=$?
  if [ "$rc" -eq 0 ]; then
    i=0
    while [ "$i" -lt "$N_ITEMS" ]; do
      case "${IT_KEY[$i]}" in
        rem0) W_REM[0]=${IT_ON[$i]} ;;
        rem1) W_REM[1]=${IT_ON[$i]} ;;
        rem2) W_REM[2]=${IT_ON[$i]} ;;
        rem3) W_REM[3]=${IT_ON[$i]} ;;
        guard) W_GUARD=${IT_ON[$i]} ;;
        herdr) W_HERDR=${IT_ON[$i]} ;;
      esac
      i=$((i+1))
    done
  fi
  return $rc
}

selected_csv() {
  local i out=""
  for i in 0 1 2 3 4; do [ "${SEL[$i]}" -eq 1 ] && out="${out:+$out,}${IDS[$i]}"; done
  printf '%s' "$out"
}

uninstall_args() {
  UARGS=(--tools "$(selected_csv)")
  [ "$PROJECT" -eq 1 ] && UARGS+=(--project)
  [ "$HERDR" -eq 1 ] && UARGS+=(--herdr)
  return 0
}

add_cmd() { NAMES+=("$1"); SCRIPTS+=("$2"); shift 2; CMDS+=("$*"); }

build_plan() {
  local args what upd
  CMDS=(); NAMES=(); SCRIPTS=(); PLAN_LINES=(); SKIP_OPENCODE=0; SKIP_PI=0; SKIP_HERMES=0
  detect
  if [ "${SEL[0]}" -eq 1 ] && [ "${SEL[1]}" -eq 1 ] && [ -z "${CLAUDE_HOME:-}" ] && [ -z "${OPENCODE_HOME:-}" ]; then SKIP_OPENCODE=1; fi
  if [ "${SEL[4]}" -eq 1 ] && [ "${SEL[2]}" -eq 1 ]; then SKIP_PI=1; fi
  if [ "${SEL[4]}" -eq 1 ] && [ "${SEL[3]}" -eq 1 ] && [ "$PROJECT" -eq 1 ]; then SKIP_HERMES=1; fi
  upd() { [ "${FOUND_INST[$1]}" -eq 1 ] && printf '  (update)'; return 0; }

  if [ "${SEL[0]}" -eq 1 ]; then
    args=""; what="skill"
    [ "$PROJECT" -eq 1 ] && args="--project"
    if [ "$PROJECT" -eq 0 ] && [ "${REM[0]}" -eq 1 ]; then args="--hook"; what="$what, session reminder hook"; fi
    if [ "$PROJECT" -eq 0 ] && [ "$GUARD" -eq 1 ]; then args="$args --guardrails"; what="$what, git guardrails"; fi
    add_cmd "Claude Code" "$HERE/claude-code/install.sh" $args
    PLAN_LINES+=("$(printf '%-12s %s%s' "Claude Code" "$what" "$(upd 0)")")
  fi
  if [ "${SEL[1]}" -eq 1 ]; then
    args=""; what="skill"
    [ "$PROJECT" -eq 1 ] && args="--project"
    if [ "$PROJECT" -eq 0 ] && [ "${REM[1]}" -eq 1 ]; then args="--apply"; what="$what, instructions entry"; fi
    if [ "$SKIP_OPENCODE" -eq 1 ]; then args="$args --skip-skill"; what="skill shared via ~/.claude/skills${what#skill}"; fi
    add_cmd "opencode" "$HERE/opencode/install.sh" $args
    PLAN_LINES+=("$(printf '%-12s %s%s' "opencode" "$what" "$(upd 1)")")
  fi
  if [ "${SEL[2]}" -eq 1 ]; then
    args=""; what="skill"
    [ "$PROJECT" -eq 1 ] && args="--project"
    if [ "$PROJECT" -eq 0 ] && [ "${REM[2]}" -eq 1 ]; then args="--apply"; what="$what, AGENTS.md block"; fi
    if [ "$SKIP_PI" -eq 1 ]; then args="$args --skip-skill"; what="skill shared via ~/.agents/skills${what#skill}"; fi
    add_cmd "pi" "$HERE/pi/install.sh" $args
    PLAN_LINES+=("$(printf '%-12s %s%s' "pi" "$what" "$(upd 2)")")
  fi
  if [ "${SEL[3]}" -eq 1 ]; then
    args=""; what="skill"
    [ "$PROJECT" -eq 1 ] && args="--project"
    if [ "$PROJECT" -eq 0 ] && [ "${REM[3]}" -eq 1 ]; then args="--apply"; what="$what, SOUL.md block"; fi
    if [ "$SKIP_HERMES" -eq 1 ]; then args="$args --skip-skill"; what="skill shared via ./.agents/skills${what#skill}"; fi
    add_cmd "Hermes Agent" "$HERE/hermes/install.sh" $args
    PLAN_LINES+=("$(printf '%-12s %s%s' "Hermes" "$what" "$(upd 3)")")
  fi
  if [ "${SEL[4]}" -eq 1 ]; then
    args=""; what="skill in ~/.agents/skills"
    [ "$PROJECT" -eq 1 ] && { args="--project"; what="skill in ./.agents/skills"; }
    add_cmd "Universal" "$HERE/universal/install.sh" $args
    PLAN_LINES+=("$(printf '%-12s %s%s' "Universal" "$what" "$(upd 4)")")
  fi

  local hl=""
  if [ "$HERDR" -eq 1 ]; then
    [ "${SEL[0]}" -eq 1 ] && hl="claude"
    [ "${SEL[1]}" -eq 1 ] && hl="${hl:+$hl,}opencode"
    [ "${SEL[2]}" -eq 1 ] && hl="${hl:+$hl,}pi"
    if [ -n "$hl" ]; then
      add_cmd "herdr integrations" "$HERE/herdr/install.sh" --tools "$hl"
      PLAN_LINES+=("$(printf '%-12s %s' "herdr" "integrations for $hl")")
    fi
  fi
}

scope_text() { if [ "$PROJECT" -eq 1 ]; then printf 'this project: %s' "$PWD"; else printf 'your home folder'; fi; }

screen_review() {
  CURSTEP="review"; BODY=()
  local l n=0 rc=0
  finalize
  if [ "$UNINSTALL" -eq 1 ]; then
    uninstall_args
    TITLE="Ready to remove czx from $(scope_text)?"
    while IFS= read -r l; do
      n=$((n+1))
      if [ "$n" -le 12 ]; then BODY+=("$l"); elif [ "$n" -eq 13 ]; then BODY+=("..."); fi
    done < <(czx_remove --dry-run "${UARGS[@]}" 2>&1 | grep -v "^dry run")
    IT_LABEL=("Remove" "Back" "Cancel")
    IT_NOTE=("Remove exactly what is listed above" "Change the tools or scope" "Leave everything as it is")
  else
    build_plan
    TITLE="Ready to install czx into $(scope_text)?"
    for l in "${PLAN_LINES[@]}"; do BODY+=("  $BUL $l"); done
    IT_LABEL=("Install" "Back" "Cancel")
    IT_NOTE=("Make exactly these changes" "Change the tools, scope or extras" "Leave everything as it is")
  fi
  if [ "$DRY" -eq 1 ]; then return 0; fi
  CUR0=0
  ui_single || rc=$?
  [ "$rc" -ne 0 ] && return $rc
  case "$CHOICE" in
    1) return 3 ;;
    2) echo "cancelled"; exit 130 ;;
  esac
  return 0
}

if [ "$ASK" -eq 1 ]; then
  ORDER=(mode scope tools options review)
  pos=0; dir=1
  while [ "$pos" -lt "${#ORDER[@]}" ]; do
    name="${ORDER[$pos]}"
    if ! applicable "$name"; then
      pos=$((pos + dir))
      if [ "$pos" -lt 0 ]; then pos=0; dir=1; fi
      continue
    fi
    rc=0
    "screen_$name" || rc=$?
    if [ "$rc" -eq 3 ]; then dir=-1; pos=$((pos - 1)); if [ "$pos" -lt 0 ]; then pos=0; dir=1; fi; else dir=1; pos=$((pos + 1)); fi
  done
fi

[ "$UNINSTALL" -eq -1 ] && UNINSTALL=0
finalize

if [ "$UPDATE" -eq 1 ]; then
  detect
  SEL=(0 0 0 0 0)
  for i in 0 1 2 3 4; do SEL[$i]=${FOUND_SKILL[$i]}; done
  if ! any_selected; then echo "nothing to update: czx is not installed in $(scope_text)"; exit 0; fi
  REM=(0 0 0 0); GUARD=0; HERDR=0
fi

if [ "$UNINSTALL" -eq 1 ]; then
  uninstall_args
  if [ "$DRY" -eq 1 ]; then
    echo "${B}Will remove${R}:"
    czx_remove --dry-run "${UARGS[@]}"
    exit 0
  fi
  cleanup_all
  czx_remove "${UARGS[@]}"
  exit 0
fi

build_plan

if [ "$ASK" -eq 0 ] || [ "$DRY" -eq 1 ]; then
  echo "${B}Plan${R}: $(scope_text)"
  for l in "${PLAN_LINES[@]}"; do echo "  $BUL $l"; done
  echo
fi

if [ "$DRY" -eq 1 ]; then
  i=0
  while [ $i -lt ${#CMDS[@]} ]; do
    echo "would run: ${SCRIPTS[$i]} ${CMDS[$i]}"
    i=$((i+1))
  done
  echo "dry run, nothing changed"
  exit 0
fi

TMPD="$(mktemp -d)"
FAIL=0
if [ "$UPDATE" -eq 1 ]; then echo "${B}Updating czx${R} ${D}in $(scope_text)${R}"; else echo "${B}Installing czx${R} ${D}into $(scope_text)${R}"; fi
i=0
while [ $i -lt ${#CMDS[@]} ]; do
  out="$TMPD/out.$i"; rc=0
  if [ "$VERBOSE" -eq 1 ]; then
    echo "${B}== ${NAMES[$i]} ==${R}"
    bash "${SCRIPTS[$i]}" ${CMDS[$i]} </dev/null 2>&1 | tee "$out" || rc=$?
  else
    [ -t 1 ] && printf '  %s %s' "$ARROW" "${NAMES[$i]}"
    bash "${SCRIPTS[$i]}" ${CMDS[$i]} </dev/null >"$out" 2>&1 || rc=$?
    [ -t 1 ] && printf '\r\033[K'
  fi
  if [ "$rc" -eq 0 ]; then
    printf '  %s%s%s %s\n' "$G" "$OK" "$R" "${NAMES[$i]}"
    if [ "$VERBOSE" -eq 0 ]; then
      grep -iE 'warn|invalid|refus|error|could not|failed' "$out" 2>/dev/null | head -3 | sed "s/^/      ${Y}!${R} /" || true
    fi
  else
    printf '  %s%s%s %s\n' "$E" "$BAD" "$R" "${NAMES[$i]}"
    [ "$VERBOSE" -eq 0 ] && sed 's/^/      /' "$out"
    FAIL=1
  fi
  i=$((i+1))
done
echo

if [ "$FAIL" -ne 0 ]; then
  echo "${E}finished with errors${R}; re-run with --verbose for the full output" >&2
  exit 1
fi

if [ "$UPDATE" -eq 1 ]; then
  echo "${G}${B}Updated.${R} Start new sessions to load the new version."
  exit 0
fi
echo "${G}${B}Done.${R} What next:"
for i in 0 1 2 3; do
  [ "${SEL[$i]}" -eq 1 ] && echo "  $BUL start a new ${SHORT[$i]} session so it loads czx"
done
if [ "${SEL[3]}" -eq 1 ] && [ "$PROJECT" -eq 1 ]; then echo "  $BUL Hermes loads project skills only after you trust the repo: run hermes skills trust here"; fi
if [ "${SEL[4]}" -eq 1 ]; then
  if [ "$PROJECT" -eq 1 ]; then echo "  $BUL restart whichever tool reads ./.agents/skills"; else echo "  $BUL restart whichever tool reads ~/.agents/skills"; fi
fi
echo "  $BUL just ask for a plan, a bug fix or a review. czx fires without being named"
if [ "$HERDR" -eq 0 ] && herdr_here; then
  echo "  $BUL inside herdr? re-run with --herdr for state tracking, or see herdr/README.md"
fi
echo "  $BUL undo anytime: ./install.sh --uninstall"
