# plan

Goal: turn an agreed idea into steps small enough to build and check one at a time.

## Pick the size

- **A few steps in one session**: a short plan below.
- **A spec for others to build from**: `references/spec-and-tickets.md`, spec section.
- **Several sessions or agents**: tickets with blocking edges, from the same reference.
- **Too big for one session, destination not yet visible**: `references/wayfinding.md`.

Skip all of it for single-file changes.

## Short plan

1. Confirm the goal and the done-test in one or two lines. If they are unclear, run `clarify.md` first.
2. State success as something checkable: a test that passes, a command that prints a value, a page that renders. "Make it work" is not a criterion.
3. Cut vertical slices. Each ends in something that runs end to end, however thin (tracer bullet). Avoid horizontal layers ("all models, then all routes").
4. Prefactor first: make the change easy, then make the easy change.
5. Order slices by dependency. Mark which can run in parallel. Write blocking edges explicitly.
6. For each slice give: files touched, the check that proves it, and the size (minutes, not days). Cut again past about an hour.
7. Name the seams where the feature will be tested. Prefer existing ones and aim for one. Confirm them with the user.
8. Flag one-way doors (migrations, public API, deleted data) and put a confirm step before each.
9. Prefer reuse. Before a slice that writes new code, check the repo, the standard library, the platform, and installed dependencies.

## Format

```
Goal: ...
Done when: ...
Seams: ...
1. [slice] -> verify: [check]
2. [slice] -> verify: [check] (blocked by 1)
Risks: ...
```

Short plans stay in chat. Long or multi-session plans go in a file in the repo so another session can pick them up.

## After

Get a yes, then continue into `build.md` one slice at a time. For a ticket graph, `build.md` points to `references/orchestrate.md`.
