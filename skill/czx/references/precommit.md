# precommit

Loaded by `verify.md` when a JavaScript or TypeScript repo has no pre-commit guardrail. Offer it. Do not install without a yes. A repo with no pre-commit hook and no CI job running its lint, typecheck, and tests is itself a finding.

Sets up Husky, lint-staged running Prettier on staged files, a Prettier config if missing, and typecheck and test steps.

1. Detect the package manager from the lockfile (`package-lock.json` npm, `pnpm-lock.yaml` pnpm, `yarn.lock` yarn, `bun.lockb` bun). Default to npm.
2. Install `husky lint-staged prettier` as dev dependencies. Apply `safety.md` to the install.
3. Run `npx husky init`. It creates `.husky/` and the `prepare` script.
4. Write `.husky/pre-commit` (no shebang for Husky v9 and later): `lint-staged`, then the package manager's `typecheck` and `test` scripts. Omit a line whose script does not exist and tell the user.
5. Write `.lintstagedrc`: `{ "*": "prettier --ignore-unknown --write" }`.
6. Create `.prettierrc` only when no Prettier config exists: two-space indent, 80 columns, double quotes, semicolons, `trailingComma` es5, `arrowParens` always.
7. Check that `.husky/pre-commit` is executable, `prepare` is `husky`, and `npx lint-staged` runs.
8. Commit with `Add pre-commit hooks (husky + lint-staged + prettier)`. The commit runs through the new hook, which doubles as the smoke test.
