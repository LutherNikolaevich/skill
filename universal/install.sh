#!/usr/bin/env bash
# Install czx to the shared Agent Skills folder, or to any skills folder you name.
#   ./install.sh               skill to ~/.agents/skills/czx
#   ./install.sh --project     skill to ./.agents/skills/czx in the current directory
#   ./install.sh --dest DIR    skill to DIR/czx, for any tool that reads SKILL.md folders
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SKILL_SRC="$HERE/../skill/czx"
DEST_ROOT="$HOME/.agents/skills"
while [ $# -gt 0 ]; do
  case "$1" in
    --project) DEST_ROOT="$PWD/.agents/skills" ;;
    --dest) [ $# -ge 2 ] || { echo "--dest needs a directory" >&2; exit 2; }; DEST_ROOT="$2"; shift ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done
[ -f "$SKILL_SRC/SKILL.md" ] || { echo "skill source not found at $SKILL_SRC" >&2; exit 1; }

DEST="$DEST_ROOT/czx"
mkdir -p "$DEST_ROOT"
rm -rf "$DEST"
cp -R "$SKILL_SRC" "$DEST"
chmod +x "$DEST/scripts/detect-checks.sh"
echo "skill installed: $DEST"
echo "no reminder was added. See universal/README.md to make the agent load it on every technical task."
