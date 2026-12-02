#!/usr/bin/env bash
# Install czx for opencode.
#   ./install.sh             skill to ~/.config/opencode/skills/czx, reminder file next to it
#   ./install.sh --apply     also add the reminder to "instructions" in opencode.json (backs it up first)
#   ./install.sh --project   skill only, to ./.opencode/skills/czx in the current directory
#   --skip-skill             do not copy the skill (another install already provides it)
# Env: OPENCODE_HOME overrides ~/.config/opencode. Safe to run again.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SKILL_SRC="$HERE/../skill/czx"
OC_HOME="${OPENCODE_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/opencode}"
APPLY=0; PROJECT=0; SKIP_SKILL=0
for a in "$@"; do
  case "$a" in
    --apply) APPLY=1 ;;
    --project) PROJECT=1 ;;
    --skip-skill) SKIP_SKILL=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done
[ -f "$SKILL_SRC/SKILL.md" ] || { echo "skill source not found at $SKILL_SRC" >&2; exit 1; }
[ "$PROJECT" -eq 1 ] && [ "$APPLY" -eq 1 ] && { echo "--apply is user-level; do not combine with --project" >&2; exit 2; }

if [ "$SKIP_SKILL" -eq 0 ] && [ -f "$HOME/.claude/skills/czx/SKILL.md" ] && [ "$PROJECT" -eq 0 ] && [ -z "${OPENCODE_HOME:-}" ]; then
  echo "note: ~/.claude/skills/czx exists and opencode already reads it. A second copy may list czx twice."
  echo "      Remove one of them, or set OPENCODE_DISABLE_CLAUDE_CODE=1 to make opencode ignore .claude skills."
fi

if [ "$PROJECT" -eq 1 ]; then DEST="$PWD/.opencode/skills/czx"; else DEST="$OC_HOME/skills/czx"; fi
if [ "$SKIP_SKILL" -eq 1 ]; then
  echo "skill: skipped (another install already provides it)"
else
  mkdir -p "$(dirname "$DEST")"
  rm -rf "$DEST"
  cp -R "$SKILL_SRC" "$DEST"
  chmod +x "$DEST/scripts/detect-checks.sh"
  echo "skill installed: $DEST"
fi

if [ "$PROJECT" -eq 1 ]; then
  echo "for the reminder in this repo, add the contents of opencode/bootstrap.md to ./AGENTS.md"
  exit 0
fi

mkdir -p "$OC_HOME"
cp "$HERE/bootstrap.md" "$OC_HOME/czx-bootstrap.md"
echo "reminder file: $OC_HOME/czx-bootstrap.md"

CFG=""
for f in "$OC_HOME/opencode.json" "$OC_HOME/opencode.jsonc"; do [ -f "$f" ] && { CFG="$f"; break; }; done

if [ "$APPLY" -eq 0 ]; then
  echo "reminder not registered yet. Either add this to opencode.json:"
  echo '    "instructions": ["~/.config/opencode/czx-bootstrap.md"]'
  echo "or paste opencode/bootstrap.md into ~/.config/opencode/AGENTS.md, or re-run with --apply."
  exit 0
fi

command -v jq >/dev/null || { echo "jq is required for --apply. Add the instructions line by hand." >&2; exit 1; }
ENTRY="$OC_HOME/czx-bootstrap.md"
[ "$OC_HOME" = "$HOME/.config/opencode" ] && ENTRY="~/.config/opencode/czx-bootstrap.md"
[ -n "$CFG" ] || { CFG="$OC_HOME/opencode.json"; echo '{"$schema":"https://opencode.ai/config.json"}' > "$CFG"; }
if ! jq -e . "$CFG" >/dev/null 2>&1; then
  echo "$CFG is not plain JSON (comments or trailing commas?). Not touching it." >&2
  echo "Add this by hand:  \"instructions\": [\"$ENTRY\"]" >&2
  exit 1
fi
if jq -e --arg e "$ENTRY" '(.instructions // []) | index($e)' "$CFG" >/dev/null; then
  echo "already listed in $CFG"
else
  cp "$CFG" "$CFG.czx-backup"
  tmp="$(mktemp)"
  jq --arg e "$ENTRY" '.instructions = ((.instructions // []) + [$e])' "$CFG" > "$tmp"
  jq -e . "$tmp" >/dev/null && mv "$tmp" "$CFG"
  echo "added to $CFG (backup: $CFG.czx-backup)"
fi
echo "restart opencode to load it."
