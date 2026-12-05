#!/usr/bin/env bash
# Static checks for the czx skill. No model calls. Run after any edit.
#   ./lint.sh            check everything, print a size table
# Checks: frontmatter, description length, every path mentioned in the skill exists, every file is reachable
# from SKILL.md, size budgets, shell syntax of every script, JSON validity of the eval files.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SK="$ROOT/skill/czx"
FAIL=0
bad() { echo "FAIL: $*"; FAIL=1; }

head -1 "$SK/SKILL.md" | grep -q '^---$' || bad "SKILL.md has no frontmatter"
grep -q '^name: czx$' "$SK/SKILL.md" || bad "frontmatter name is not czx"
dlen="$(awk '/^description:/{print length($0)-13}' "$SK/SKILL.md")"
[ -n "$dlen" ] && [ "$dlen" -le 1024 ] || bad "description is ${dlen:-missing} chars (limit 1024)"

cd "$SK"
mentions() { grep -hoE '(branches|references|scripts)/[A-Za-z0-9._-]+\.(md|sh)' "$@" | sort -u; }
for f in $(mentions SKILL.md branches/*.md references/*.md scripts/*); do [ -e "$f" ] || bad "mentioned but missing: $f"; done

seen="SKILL.md"; queue="SKILL.md"
while [ -n "$queue" ]; do
  next=""
  for q in $queue; do
    for m in $(mentions "$q"); do
      case " $seen " in *" $m "*) ;; *) [ -e "$m" ] && { seen="$seen $m"; next="$next $m"; } ;; esac
    done
  done
  queue="$next"
done
for f in branches/*.md references/*.md scripts/*; do
  case " $seen " in *" $f "*) ;; *) bad "unreachable from SKILL.md: $f" ;; esac
done

budget() { local f="$1" max="$2" n; n="$(wc -c < "$f" | tr -d ' ')"; [ "$n" -le "$max" ] || bad "$f is $n bytes (budget $max)"; }
budget SKILL.md 5200
for f in branches/*.md; do budget "$f" 5000; done
for f in references/*.md; do budget "$f" 4500; done

cd "$ROOT"
for f in install.sh */install.sh claude-code/*.sh evals/*.sh tests/*.sh skill/czx/scripts/*.sh; do bash -n "$f" 2>/dev/null || bad "shell syntax: $f"; done
if command -v jq >/dev/null 2>&1; then
  for f in evals/*.json claude-code/settings-snippet.json .claude-plugin/*.json hooks/hooks.json package.json; do jq -e . "$f" >/dev/null 2>&1 || bad "invalid JSON: $f"; done
fi

printf '\n%-34s %7s %8s\n' file bytes ~tokens
for f in "$SK/SKILL.md" "$SK"/branches/*.md "$SK"/references/*.md; do
  n="$(wc -c < "$f" | tr -d ' ')"
  printf '%-34s %7s %8s\n' "${f#$SK/}" "$n" "$(( (n + 3) / 4 ))"
done
core=$(( $(wc -c < "$SK/SKILL.md") + $(wc -c < "$SK/branches/terse.md") ))
echo
echo "loaded on every technical turn (SKILL.md + terse.md): ~$(( core / 4 )) tokens"
[ "$FAIL" -eq 0 ] && echo "lint ok" || { echo "lint failed"; exit 1; }
