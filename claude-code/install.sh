#!/usr/bin/env bash
# Install czx for Claude Code.
#   ./install.sh             skill only, to ~/.claude/skills/czx
#   ./install.sh --hook      also add the SessionStart hook (edits ~/.claude/settings.json, backs it up first)
#   ./install.sh --project   skill only, to ./.claude/skills/czx in the current directory
#   --guardrails             also block risky git commands (push, reset --hard, clean -f, branch -D) with a PreToolUse hook
#   --skip-skill             do not copy the skill (another install already provides it)
# Env: CLAUDE_HOME overrides ~/.claude. Safe to run again.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SKILL_SRC="$HERE/../skill/czx"
CLAUDE_HOME="${CLAUDE_HOME:-$HOME/.claude}"
HOOK=0; GUARD=0; PROJECT=0; SKIP_SKILL=0
for a in "$@"; do
  case "$a" in
    --hook) HOOK=1 ;;
    --guardrails) GUARD=1 ;;
    --project) PROJECT=1 ;;
    --skip-skill) SKIP_SKILL=1 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done
[ -f "$SKILL_SRC/SKILL.md" ] || { echo "skill source not found at $SKILL_SRC" >&2; exit 1; }
{ [ "$HOOK" -eq 1 ] || [ "$GUARD" -eq 1 ]; } && [ "$PROJECT" -eq 1 ] && { echo "--hook and --guardrails are user-level; do not combine with --project" >&2; exit 2; }

if [ "$PROJECT" -eq 1 ]; then DEST="$PWD/.claude/skills/czx"; else DEST="$CLAUDE_HOME/skills/czx"; fi
if [ "$SKIP_SKILL" -eq 1 ]; then
  echo "skill: skipped (another install already provides it)"
else
  mkdir -p "$(dirname "$DEST")"
  rm -rf "$DEST"
  cp -R "$SKILL_SRC" "$DEST"
  chmod +x "$DEST/scripts/detect-checks.sh"
  echo "skill installed: $DEST"
fi

SETTINGS="$CLAUDE_HOME/settings.json"
HOOK_DEST="$CLAUDE_HOME/hooks/czx-session-start.sh"

if [ "$PROJECT" -eq 1 ]; then
  echo "project install: the hook is user-level, so it was not added. Run without --project and with --hook for that."
  exit 0
fi
if [ "$HOOK" -eq 0 ] && [ "$GUARD" -eq 0 ]; then
  echo "hook not installed. Without it the skill fires less often. Re-run with --hook, or merge claude-code/settings-snippet.json yourself."
  exit 0
fi

command -v jq >/dev/null || { echo "jq is required for --hook and --guardrails. Merge claude-code/settings-snippet.json by hand instead." >&2; exit 1; }
mkdir -p "$CLAUDE_HOME/hooks"
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"
jq -e . "$SETTINGS" >/dev/null 2>&1 || { echo "$SETTINGS is not valid JSON. Not touching it. Merge claude-code/settings-snippet.json by hand." >&2; exit 1; }

BACKED_UP=0
backup_once() { [ "$BACKED_UP" -eq 1 ] || { cp "$SETTINGS" "$SETTINGS.czx-backup"; BACKED_UP=1; }; }

if [ "$HOOK" -eq 1 ]; then
  cp "$HERE/session-start.sh" "$HOOK_DEST"
  chmod +x "$HOOK_DEST"
  if jq -e 'any(.hooks.SessionStart[]?; any(.hooks[]?; (.command // "") | contains("czx-session-start")))' "$SETTINGS" >/dev/null; then
    echo "hook already registered in $SETTINGS"
  else
    backup_once
    tmp="$(mktemp)"
    jq --arg cmd "$HOOK_DEST" --argjson entry "$(jq -c '.hooks.SessionStart[0]' "$HERE/settings-snippet.json")" \
       '.hooks.SessionStart = ((.hooks.SessionStart // []) + [($entry | .hooks[0].command = $cmd)])' "$SETTINGS" > "$tmp"
    jq -e . "$tmp" >/dev/null && mv "$tmp" "$SETTINGS"
    echo "hook registered in $SETTINGS (backup: $SETTINGS.czx-backup)"
  fi
fi

if [ "$GUARD" -eq 1 ]; then
  GUARD_DEST="$CLAUDE_HOME/hooks/czx-block-dangerous-git.sh"
  cp "$HERE/block-dangerous-git.sh" "$GUARD_DEST"
  chmod +x "$GUARD_DEST"
  if jq -e 'any(.hooks.PreToolUse[]?; any(.hooks[]?; (.command // "") | contains("czx-block-dangerous-git")))' "$SETTINGS" >/dev/null; then
    echo "guardrails already registered in $SETTINGS"
  else
    backup_once
    tmp="$(mktemp)"
    jq --arg cmd "$GUARD_DEST" \
       '.hooks.PreToolUse = ((.hooks.PreToolUse // []) + [{"matcher":"Bash","hooks":[{"type":"command","command":$cmd}]}])' "$SETTINGS" > "$tmp"
    jq -e . "$tmp" >/dev/null && mv "$tmp" "$SETTINGS"
    echo "guardrails registered in $SETTINGS (backup: $SETTINGS.czx-backup)"
  fi
fi
echo "restart Claude Code to load it."
