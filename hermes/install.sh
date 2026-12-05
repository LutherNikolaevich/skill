#!/usr/bin/env bash
# Install czx for Hermes Agent.
#   ./install.sh             skill only, to ~/.hermes/skills/czx
#   ./install.sh --apply     also add the reminder block to ~/.hermes/SOUL.md, backed up first
#   ./install.sh --project   skill only, to ./.hermes/skills/czx (run `hermes skills trust` in that repo)
#   --skip-skill             do not copy the skill (another install already provides it)
# Env: HERMES_HOME overrides ~/.hermes. Safe to run again.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SKILL_SRC="$HERE/../skill/czx"
HM_HOME="${HERMES_HOME:-$HOME/.hermes}"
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

if [ "$PROJECT" -eq 1 ]; then DEST="$PWD/.hermes/skills/czx"; else DEST="$HM_HOME/skills/czx"; fi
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
  echo "Hermes loads project skills only after you trust the repo: run 'hermes skills trust' there."
  echo "for the reminder in this repo, add the contents of hermes/bootstrap.md to ./AGENTS.md"
  exit 0
fi

if [ "$APPLY" -eq 0 ]; then
  echo "reminder not added. Without it the skill fires less often."
  echo "Re-run with --apply, or paste hermes/bootstrap.md into $HM_HOME/SOUL.md yourself."
  exit 0
fi

TARGET="$HM_HOME/SOUL.md"
if [ ! -f "$TARGET" ]; then
  echo "could not add the reminder: $TARGET does not exist yet. Hermes creates it on first run, and a file made here would replace its default identity. Run hermes once, then re-run with --apply." >&2
  exit 0
fi

if grep -q 'czx:start' "$TARGET"; then
  echo "reminder already in $TARGET"
else
  cp "$TARGET" "$TARGET.czx-backup"
  {
    [ -s "$TARGET" ] && printf '\n'
    printf '<!-- czx:start -->\n'
    cat "$HERE/bootstrap.md"
    printf '<!-- czx:end -->\n'
  } >> "$TARGET"
  echo "reminder added to $TARGET"
  echo "backup: $TARGET.czx-backup"
fi
echo "start a new Hermes session to load it."
