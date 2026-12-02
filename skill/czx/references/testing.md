# testing

Loaded by `build.md` and `debug.md` for any work that writes tests.

## A good test

It verifies behavior through a public interface and reads like a spec: "user can check out with a valid cart". It survives a refactor because it never looks at internal structure. One logical assertion per test.

## Seams: where tests go

A seam is the public boundary you test at: the place you observe behavior without reaching inside.

- Name the seams before the first test, one line each: what it catches, what it misses.
- Prefer an existing seam. Take the highest seam that reaches the behavior. The ideal count for a feature is one.
- For non-trivial or new seams, confirm them with the user first. Write no test at an unconfirmed seam.
- If the shape of the interface itself is in question, read `design.md`.

## The loop

- Red before green. Write the failing test, watch it fail for the right reason, then write only enough code to pass.
- One slice per cycle: one seam, one test, one minimal implementation. Each test is a tracer bullet that reflects what the last cycle taught.
- Tidy only what your own change made messy. Wider refactors belong to `review.md`.
- Run the typechecker and the single test file often. Run the full suite once at the end.

## Anti-patterns

- **Implementation-coupled.** Mocks internal collaborators, tests private methods, asserts call counts or order, or verifies through a side channel (querying the database instead of using the interface). The tell: the test breaks on a refactor that keeps behavior.
- **Tautological.** The expected value is computed the way the code computes it, so the test passes by construction. Take expected values from an independent source: a literal, a worked example, the spec. `calculateTotal([{price:10},{price:5}])` is expected to be `15`, never `items.reduce(...)`.
- **Horizontal slicing.** Writing all tests first, then all code, tests an imagined shape. Work in vertical slices.
- **Loosened to pass.** Deleting a test, skipping it, or weakening an assertion to get green. Fix the code, or say the test is wrong and why.

## Mocking

Mock at system boundaries only: external APIs, time and randomness, and sometimes the database or file system (prefer a local stand-in such as an in-memory or temp-directory version).

Never mock your own modules or internal collaborators.

Design boundaries so they are easy to fake:

- Pass dependencies in rather than constructing them inside the function.
- Give each external operation its own function (`getUser`, `createOrder`) instead of one generic `fetch(endpoint, options)`. Each fake then returns one shape and needs no branching.
