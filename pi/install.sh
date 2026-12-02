#!/usr/bin/env bash
# Install czx for pi.
#   ./install.sh             skill only, to ~/.pi/agent/skills/czx
#   ./install.sh --apply     also add the reminder to your global context file (AGENTS.md), backed up first
#   ./install.sh --project   skill only, to ./.pi/skills/czx in the current directory
#   --skip-skill             do not copy the skill (another install already provides it)
# Env: PI_CODING_AGENT_DIR overrides ~/.pi/agent. Safe to run again.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SKILL_SRC="$HERE/../skill/czx"
PI_DIR="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"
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

if [ "$SKIP_SKILL" -eq 0 ] && [ "$PROJECT" -eq 0 ] && [ -f "$HOME/.agents/skills/czx/SKILL.md" ]; then
  echo "note: ~/.agents/skills/czx exists and pi also reads it. Pi keeps the first copy it finds and warns about the other. Remove one."
fi

if [ "$PROJECT" -eq 1 ]; then DEST="$PWD/.pi/skills/czx"; else DEST="$PI_DIR/skills/czx"; fi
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
  echo "for the reminder in this repo, add the contents of pi/bootstrap.md to ./AGENTS.md"
  echo "run /reload in pi (or restart it) to pick up the skill."
  exit 0
fi

if [ "$APPLY" -eq 0 ]; then
  echo "reminder not added. Without it the skill fires less often."
  echo "Re-run with --apply, or paste pi/bootstrap.md into $PI_DIR/AGENTS.md yourself."
  echo "run /reload in pi (or restart it) to pick up the skill."
  exit 0
fi

mkdir -p "$PI_DIR"
TARGET=""
for n in AGENTS.override.md AGENTS.md AGENTS.MD CLAUDE.md CLAUDE.MD; do
  [ -f "$PI_DIR/$n" ] && { TARGET="$PI_DIR/$n"; break; }
done
[ -n "$TARGET" ] || TARGET="$PI_DIR/AGENTS.md"

if [ -f "$TARGET" ] && grep -q 'czx:start' "$TARGET"; then
  echo "reminder already in $TARGET"
else
  if [ -f "$TARGET" ]; then cp "$TARGET" "$TARGET.czx-backup"; fi
  {
    [ -s "$TARGET" ] && printf '\n'
    printf '<!-- czx:start -->\n'
    cat "$HERE/bootstrap.md"
    printf '<!-- czx:end -->\n'
  } >> "$TARGET"
  echo "reminder added to $TARGET"
  [ -f "$TARGET.czx-backup" ] && echo "backup: $TARGET.czx-backup"
fi
echo "run /reload in pi (or restart it) to load it."
