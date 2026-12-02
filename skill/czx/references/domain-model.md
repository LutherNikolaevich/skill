# domain-model

Loaded by `clarify.md` and `architect.md` when the work changes the project's language or records a decision. Reading a glossary for vocabulary needs no branch. This reference is for changing the model.

## Where it lives

Follow what the repo already has. Otherwise:

- `GLOSSARY.md` at the root for a single context.
- `GLOSSARY-MAP.md` at the root when there are several contexts. It lists each context, where its `GLOSSARY.md` lives, and how contexts relate (who emits events, who consumes, which types are shared).
- `docs/adr/0001-slug.md`, numbered upward, for decisions.

Create files lazily, when the first term or decision needs one.

## While discussing

- **Challenge terms.** When the user's word conflicts with the glossary, say so: "The glossary defines cancellation as X, you seem to mean Y."
- **Sharpen fuzzy words.** Propose one canonical term: "account: Customer or User?"
- **Stress-test with scenarios.** Invent edge cases that force the boundary between two concepts to be exact.
- **Cross-check the code.** When the user states how something works, check the code and surface any contradiction.
- **Write it down as terms settle,** not in a batch at the end.

## Glossary format

```
# {Context name}

{One or two sentences: what this context is and why it exists.}

## Language

**Order**:
{One or two sentences: what it is.}
_Avoid_: Purchase, transaction
```

Rules: pick one best word and list the rest under `_Avoid_`. Define what a term is, not what it does. Bold other glossary terms inside a definition. Include only terms specific to this project, never general programming concepts. No implementation details: a glossary is not a spec or a scratch pad. Group under subheadings when clusters appear.

## ADRs

Offer an ADR only when all three hold:

1. Hard to reverse: changing your mind later costs meaningfully.
2. Surprising without context: a future reader will wonder why.
3. A real trade-off: genuine alternatives existed and one was picked for stated reasons.

Format: a title and one to three sentences of context, decision, and reason. Add "Considered options" only when the rejected alternatives are worth remembering, and "Consequences" only when downstream effects are non-obvious.

What qualifies: architectural shape, integration patterns between contexts, technology choices with lock-in, boundary and scope decisions, deliberate deviations from the obvious path, constraints not visible in the code, and non-obvious rejected alternatives.

When code moves away from an ADR, write a new ADR for the new decision, list the old approach under its considered options, and delete the old ADR. Git keeps the history.
