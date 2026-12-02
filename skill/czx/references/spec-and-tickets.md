# spec and tickets

Loaded by `plan.md` (specs, tickets) and `triage.md` (agent briefs).

## Where to publish

Use what the repo already uses. Detect it, never require setup:

1. A git remote on GitHub and a working `gh`: GitHub issues.
2. Another tracker only when a CLI or connector for it is present.
3. Otherwise local Markdown under `.scratch/<feature-slug>/` (add it to `.gitignore` if the user wants it private).

Ask once if two are plausible. Apply a triage label such as `ready-for-agent` only when the repo already has that label.

## Spec

Synthesize the conversation. Do not interview. Explore the repo first, use its glossary vocabulary, and respect its ADRs.

Sketch the seams where the feature will be tested. Prefer existing seams, take the highest one, and keep the count near one. Confirm them with the user. Then write:

```
## Problem Statement
The problem from the user's perspective.

## Solution
The solution from the user's perspective.

## User Stories
A long, numbered list: "As an <actor>, I want <feature>, so that <benefit>". Cover every aspect.

## Implementation Decisions
Modules built or changed, their interfaces, schema changes, API contracts, architectural decisions.
No file paths and no code snippets: they go stale. Exception: a prototype snippet that encodes a decision more precisely than prose (state machine, reducer, schema), trimmed to the decision-rich part and marked as from a prototype.

## Testing Decisions
What makes a good test here (external behavior only), which modules are tested at which seams, and prior art in the repo.

## Out of Scope

## Further Notes
```

## Tickets

Break a spec, plan, or conversation into tracer-bullet tickets.

- Each ticket cuts a narrow but complete path through every layer: schema, API, UI, tests.
- Each is demoable or verifiable alone and fits one fresh context window.
- Do prefactoring first: make the change easy, then make the easy change.
- Give every ticket its blocking edges: the tickets that must finish first. No blockers means startable now. The **frontier** is every ticket whose blockers are all done.

**Wide refactors** (one mechanical change whose blast radius spans the codebase, such as renaming a column or retyping a shared symbol) cannot be vertical slices, because no single edit lands green. Sequence them as expand, migrate, contract:

1. Expand: add the new form beside the old.
2. Migrate call sites in batches sized by blast radius (per package or directory), each batch its own ticket blocked by the expand. CI stays green because the old form still exists.
3. Contract: delete the old form in a ticket blocked by every migrate batch.

If batches cannot stay green alone, share one integration branch and let a final integrate-and-verify ticket be the only place green is promised.

Before publishing, show the numbered breakdown (title, blocked by, what it delivers) and ask: granularity right? blocking edges right? merge or split anything? Iterate until approved. Publish blockers first so later tickets can reference real ids, and use the tracker's native blocking links when it has them. Do not close or edit the parent issue.

Ticket shape:

```
# NN: Title
What to build: the end-to-end behavior, from the user's side, not a layer list.
Blocked by: tickets, or "None".
- [ ] Acceptance criterion
```

## Agent brief

A brief is the contract an agent works from when an issue is ready for it. Write for durability, because the issue may wait weeks while the code changes.

- Describe interfaces, types, and behavioral contracts. Never file paths or line numbers.
- Describe what, not how. The agent explores and decides the implementation.
- Give concrete, independently testable acceptance criteria.
- State what is out of scope.

```
## Agent Brief
Category: bug / enhancement
Summary: one line
Current behavior: what happens now
Desired behavior: what should happen, including edge cases and errors
Key interfaces: types, signatures, config shapes to change, and why
Acceptance criteria: - [ ] testable item
Out of scope: adjacent things not to touch
```
