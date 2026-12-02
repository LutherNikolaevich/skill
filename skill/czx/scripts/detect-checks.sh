#!/usr/bin/env bash
# Print the checks this repo already defines (tests, lint, types, build).
# Does not run anything. Usage: detect-checks.sh [dir]
set -u
cd "${1:-.}" || exit 1
found=0
say() { printf '%s\n' "$1"; found=1; }

if [ -f package.json ]; then
  pm=npm
  [ -f yarn.lock ] && pm=yarn
  [ -f pnpm-lock.yaml ] && pm=pnpm
  if [ -f bun.lockb ] || [ -f bun.lock ]; then pm=bun; fi
  for key in test lint typecheck type-check check build; do
    if grep -Eq "\"$key\"[[:space:]]*:" package.json; then
      if [ "$key" = test ]; then say "$pm test"; else say "$pm run $key"; fi
    fi
  done
  if [ -f tsconfig.json ] && ! grep -Eq '"(typecheck|type-check)"[[:space:]]*:' package.json; then
    say "npx tsc --noEmit"
  fi
fi

if [ -f pyproject.toml ] || [ -f pytest.ini ] || [ -f setup.cfg ] || [ -f tox.ini ] || [ -d tests ]; then
  say "pytest"
fi
if [ -f pyproject.toml ]; then
  grep -q '^\[tool\.ruff' pyproject.toml && say "ruff check ."
  grep -q '^\[tool\.mypy' pyproject.toml && say "mypy ."
fi

[ -f go.mod ] && { say "go vet ./..."; say "go test ./..."; }
[ -f Cargo.toml ] && { say "cargo clippy"; say "cargo test"; }

for mk in Makefile makefile GNUmakefile; do
  if [ -f "$mk" ]; then
    for t in test lint check typecheck; do
      grep -Eq "^$t:" "$mk" && say "make $t"
    done
    break
  fi
done
for jf in justfile Justfile; do
  if [ -f "$jf" ]; then
    for t in test lint check typecheck; do
      grep -Eq "^$t( |:)" "$jf" && say "just $t"
    done
    break
  fi
done

[ -d .github/workflows ] && printf '%s\n' "CI config: .github/workflows (read it to see what CI runs)"

[ "$found" -eq 0 ] && echo "No checks found. Say so in the report; do not invent one."
exit 0
