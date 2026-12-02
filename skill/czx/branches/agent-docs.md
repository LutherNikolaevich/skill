# agent-docs

Goal: write documents an agent will read (a skill, an `AGENTS.md` or `CLAUDE.md`, a doc reached by a pointer) so the agent takes the same process on every run.

## Context pointers

A context pointer is a reference held in context that names out-of-context material and the condition for reaching it. A skill description is one. A line in `AGENTS.md` naming a doc is another. The pointer's wording, not its target, decides when and how reliably the agent reaches the material.

- State what the material is, then list the distinct branches that should trigger it.
- Put the leading word first, since the pointer does its triggering work there.
- One trigger per branch. Synonyms for one branch are one branch written twice.
- Cut identity the body already carries. Every word of an always-loaded pointer costs on every turn.

## Two loads

- **Context load**: always-loaded material (an `AGENTS.md` line, a skill description) costs tokens and attention whether or not it fires.
- **Cognitive load**: the cost to the human of remembering which documents exist. It is the price of agency. Spend it where human judgement matters.

Material behind a pointer escapes context load at the price of the pointer line.

## Information hierarchy

1. **In-file steps**: what the agent does, in order.
2. **In-file reference**: rules and facts consulted on demand.
3. **Disclosed reference**: pushed to a separate file behind a pointer and loaded only when it fires.

Inline what every branch needs. Push behind a pointer what only some branches reach. Keep a concept's definition, rules, and caveats under one heading (co-location). A document that is simply too long thins attention (sprawl), so disclose and split by branch or sequence.

## Steps and completion criteria

End every step on a completion criterion: the condition that separates done from not done. Make it clear (a vague bound invites premature completion) and demanding ("every modified model accounted for" forces more legwork than "produce a change list"). The best criteria are checkable and exhaustive. Split a sequence when the visible later steps tempt the agent to rush the current one.

## Wording

- **Leading words.** Reuse compact concepts the model already knows (tracer bullet, fog of war, red, tight) and repeat the token, never the sentence. A made-up word recruits no prior knowledge, so you pay in definition tokens.
- **State the positive.** A prohibition drags the forbidden behavior into context. Name the target behavior. Keep a negation only as a hard guardrail that has no positive phrasing, and pair it with the target.
- **Single source of truth.** One authoritative place for each meaning. Duplication costs tokens and inflates prominence.
- **The environment is a source of truth.** A document that restates `package.json` scripts, config, or `--help` output is a cache. Cache only what the agent cannot find by looking: the unwritten convention, the reason behind a choice, the gotcha no config confesses.
- **Prune no-ops.** An instruction the model already follows by default pays load to say nothing. Delete the whole sentence. If a word is too weak to beat the default, swap it for a stronger one.
- **Prune sediment.** Remove lines that never bore on the task or went stale.

## Skills specifically

- Frontmatter: lowercase-hyphen `name`, and a `description` that states when to use it.
- Model-invoked skills keep a description (permanent context load for discoverability). User-invoked skills strip it (zero context load, paid in memory). Choose model invocation only when the agent, or another skill, must reach it unaided.
- Split off a model-invoked skill only when a distinct trigger word you really use should fire it alone.
- When user-invoked skills multiply, add one user-invoked router skill that names them.

## Where things go

- `AGENTS.md` and `CLAUDE.md` reach every run, so use them sparingly, mostly for navigation pointers.
- `CODING_STANDARDS.md` is read during review, not implementation. Add pointers into docs folders past about 1,000 lines.
- Docs are reference files reached by pointers. Look for an existing doc before writing a new one.
- Skills hold docs whose description belongs in context, or user-invoked commands.
