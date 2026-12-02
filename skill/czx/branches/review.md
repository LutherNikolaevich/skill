# review

Goal: review like the senior dev who gets paged when this breaks.

## Scope

Default: the current diff. Narrow or widen on request: uncommitted, staged, a branch, a PR, a file, or the whole repo (audit). For an audit, map first: entry points, how data moves, expected load. Then review.

Pin a fixed point for branch and PR reviews. Use what the user gave (SHA, branch, tag, `main`, `HEAD~5`) and ask if none. Run `git rev-parse <ref>` and confirm the diff is non-empty before going further, then use `git diff <ref>...HEAD` (three dots, against the merge-base) and `git log <ref>..HEAD --oneline`.

Read the code the change touches, not only the diff. A rename in one file can crash an untouched caller.

## Two axes

Run both and keep them separate so one does not bias the other. Use parallel subagents with fresh context when the diff is large and the harness has them.

1. **Spec**: does the change do what the issue, spec, or request asked? Nothing missing, nothing extra.
   - Find the spec in this order: issue references in commit messages (`#123`, `Closes #45`); a path the user gave; a file under `docs/`, `specs/`, or `.scratch/` matching the branch or feature. If none exists, ask. If there is none, skip this axis and say so.
   - Report: requirements that are missing or partial; behavior nobody asked for (scope creep); requirements that look implemented but look wrong. Quote the spec line for each.
2. **Standards**: does it follow this repo's documented standards, and is it free of the smell baseline in `references/smells.md`?
   - Look for `CODING_STANDARDS.md`, `CONTRIBUTING.md`, `AGENTS.md`, `CLAUDE.md`, and lint and format config. Cite the file and rule for each breach.
   - Baseline smells are judgement calls and a documented standard overrides them. Skip anything tooling already enforces.

Do not merge or re-rank across axes. A change can pass one and fail the other, and a merged list hides that. End each axis with its count and its worst finding. Do not name one overall winner.

## What to check

- Bugs and edge cases: empty, null, large, concurrent, malformed.
- Security: injection, path traversal, auth, secrets, unsafe input at trust boundaries.
- Real load: N+1 queries, unbounded loops or memory, missing limits.
- Risky logic without a test.
- Error handling that can lose data or fail silently.
- Code that can be deleted, reused from the repo, or replaced by the platform.
- Changes unrelated to the request.
- Deleted or skipped tests, loosened assertions, and new mocks that replace real dependencies. Flag each as `must`.
- Edits to lockfiles, CI configs, Dockerfiles, package scripts, hooks, or agent rules files. Read them in full, not from the PR summary.
- New or upgraded dependencies. Apply `safety.md`.

## Output

Most important first. One finding per line, with severity:

```
L42 [must] null deref when user has no email. Guard it.
src/routes/feed.js [must] untouched file now crashes: field renamed. Update caller.
L88 [should] no test for the parser branch.
L130 [cut] helper duplicates lib.parse. Delete.
L61 [nit] possible Feature Envy: order total logic lives in Cart.
```

Severity: `must` (blocks merge), `should` (fix soon), `nit` (optional), `cut` (delete).

For a `must`, add one line: what goes wrong, and what happens if skipped.

End with a verdict: fix X first, or "ok to merge". Say what you did not check.

## Writing the PR description

Use `branches/pr.md`.
