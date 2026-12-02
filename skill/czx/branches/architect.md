# architect

Goal: keep the design easy to change. Agents speed up coding and also speed up entropy, so design gets attention every day, not once.

## When to run

Questions of structure, module boundaries, naming, coupling, or tech debt. Also when a change keeps touching too many files.

## Vocabulary

Use the terms in `references/design.md` exactly: module, interface, depth, seam, adapter, leverage, locality. Name domain concepts with the repo's glossary words (`references/domain-model.md`). Do not drift into component, service, API, or boundary.

## Principles

- **Deep modules.** A lot of behavior behind a small interface. Avoid many shallow modules that only pass data along.
- **Clean seams.** Put the boundary where behavior can change independently. Test through the interface, never around it.
- **Shared language.** One term per concept, the same in code, tests, docs, and conversation. A fuzzy or doubled term is a design smell.
- **No layer for one caller.** One adapter is a hypothetical seam. Two make it real.
- **Reuse before create.** Existing module, standard library, platform, installed dependency.

## How

1. **Scope first.** Use the direction the user named. Otherwise read `git log --oneline` far back and let the files that keep changing pull your attention, because deepening pays off where change happens. Read the glossary and any ADRs in that area. An ADR records a decision not to re-litigate.
2. **Explore** and note friction: understanding one concept means bouncing between many small modules; a module's interface is nearly as complex as its body; pure functions extracted for testability while the real bugs hide in how they are called; coupled modules leaking across seams; code that is untested or hard to test through its interface. Apply the deletion test to anything shallow: deleting it concentrates complexity (a signal) or only moves it.
3. **List candidates**, ranked by daily pain. For each: the files involved, the friction, the proposed change in plain words, the gain in locality and leverage, how tests improve, and a strength of `strong`, `worth exploring`, or `speculative`. Mark any candidate that contradicts an ADR and say why it is worth reopening. Do not list every refactor an ADR forbids.
4. **Present the top few and recommend one.** Propose no interfaces yet. This is a survey, not a rescue, and no refactor happens unasked.
5. **When the user picks one**, run `clarify.md` on it: constraints, dependencies and their category, the shape of the deepened module, what sits behind the seam, which tests survive. Update the glossary as terms settle. When the user rejects a candidate for a load-bearing reason a future reviewer would need, offer an ADR so it is not suggested again. Skip ephemeral reasons.
6. **For alternative interfaces,** use "design it twice" in `references/design.md`.
7. Then `plan.md`, then `build.md`.

## Rules

- Keep refactors behavior-preserving. Tests green before and after.
- One refactor per change. Do not mix with features.
- Rename everywhere in one pass, or not at all.
- When tests are written at the new interface, delete the old unit tests on the shallow modules.

## Output

Short ranked list, each item a few lines, plus a recommendation. When the user wants a visual report, write one self-contained HTML file with a before and after sketch per candidate into the system temp directory, never into the repo.
