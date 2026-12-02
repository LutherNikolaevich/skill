#!/usr/bin/env bash
# Remove czx completely: skill folders, hooks, reminder entries, backups, and folders it created.
#   ./uninstall.sh                     home install, every tool where czx is found
#   ./uninstall.sh --tools claude,pi   limit to some tools (claude, opencode, pi, universal, all)
#   ./uninstall.sh --project           the install in the current directory instead of your home
#   ./uninstall.sh --herdr             also run herdr integration uninstall for the chosen tools
#   ./uninstall.sh --list              print what is found, remove nothing
#   ./uninstall.sh --dry-run           show what would be removed, remove nothing
# Env: CLAUDE_HOME, OPENCODE_HOME, PI_CODING_AGENT_DIR as in the installers. Safe to run again.
set -euo pipefail

TOOLS=""; PROJECT=0; HERDR=0; LIST=0; DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --tools) [ $# -ge 2 ] || { echo "--tools needs a list" >&2; exit 2; }; TOOLS="$2"; shift ;;
    --project) PROJECT=1 ;;
    --herdr) HERDR=1 ;;
    --list) LIST=1 ;;
    --dry-run) DRY=1 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
OC_HOME="${OPENCODE_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/opencode}"
PI_DIR="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"

if [ "$PROJECT" -eq 1 ]; then
  CL_SKILL="$PWD/.claude/skills/czx"
  OC_SKILL="$PWD/.opencode/skills/czx"
  PI_SKILL="$PWD/.pi/skills/czx"
  UNI_SKILL="$PWD/.agents/skills/czx"
else
  CL_SKILL="$CLAUDE_HOME/skills/czx"
  OC_SKILL="$OC_HOME/skills/czx"
  PI_SKILL="$PI_DIR/skills/czx"
  UNI_SKILL="$HOME/.agents/skills/czx"
fi
CL_SETTINGS="$CLAUDE_HOME/settings.json"
CL_HOOKS=("$CLAUDE_HOME/hooks/czx-session-start.sh" "$CLAUDE_HOME/hooks/czx-block-dangerous-git.sh")
OC_BOOT="$OC_HOME/czx-bootstrap.md"
OC_CFGS=("$OC_HOME/opencode.json" "$OC_HOME/opencode.jsonc")
PI_CTX=("$PI_DIR/AGENTS.override.md" "$PI_DIR/AGENTS.md" "$PI_DIR/AGENTS.MD" "$PI_DIR/CLAUDE.md" "$PI_DIR/CLAUDE.MD")

FOUND=()
rec() { FOUND+=("$1: $2"); }

detect() {
  local f
  [ -e "$CL_SKILL" ] && rec claude "skill $CL_SKILL"
  [ -e "$OC_SKILL" ] && rec opencode "skill $OC_SKILL"
  [ -e "$PI_SKILL" ] && rec pi "skill $PI_SKILL"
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
  fi
  return 0
}

tool_selected() { case ",$SELECTED," in *",$1,"*) return 0 ;; esac; return 1; }

has_tool_found() {
  local line
  for line in ${FOUND[@]+"${FOUND[@]}"}; do [ "${line%%:*}" = "$1" ] && return 0; done
  return 1
}

detect
if [ "$LIST" -eq 1 ]; then
  for line in ${FOUND[@]+"${FOUND[@]}"}; do echo "$line"; done
  exit 0
fi

if [ -z "$TOOLS" ]; then
  SELECTED=""
  for t in claude opencode pi universal; do has_tool_found "$t" && SELECTED="${SELECTED:+$SELECTED,}$t"; done
elif [ "$TOOLS" = "all" ]; then
  SELECTED="claude,opencode,pi,universal"
else
  SELECTED=""
  IFS=',' read -r -a req <<< "$TOOLS"
  for t in "${req[@]}"; do
    t="$(printf '%s' "$t" | tr 'A-Z' 'a-z' | tr -d ' ')"
    [ "$t" = "claude-code" ] && t="claude"
    case "$t" in claude|opencode|pi|universal) SELECTED="${SELECTED:+$SELECTED,}$t" ;; *) echo "unknown tool: $t (use claude, opencode, pi, universal, all)" >&2; exit 2 ;; esac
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
