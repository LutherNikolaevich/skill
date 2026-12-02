# pr

Goal: a PR body a reviewer can judge in a minute. Skip preambles, keep prose brief, and use the project's glossary words.

## Template

```
## Summary
<diagram, diff sketch, or tree>

## Evidence
- Before: <screenshot, output, or failing test run>
  After: <screenshot, output, or passing test run>

## Merge Danger
Door: <one-way or two-way>
Blast radius: <one word>
<optional: what could go wrong on merge>
```

## Summary

Pick the smallest view that makes the key point, placed next to the short text it supports. Use one or several, rarely all.

- Logic or an algorithm: pseudocode.
- Runtime control flow: a call tree.
- UI structure: a component tree, including state and module boundaries that matter.
- A broad refactor: a shallow file tree with a one-line job per folder.
- Interaction or data flow: a Mermaid sequence diagram.
- What changes where the surrounding shape already exists: a `diff` block shaped to the topic (component tree, file layout, call tree, or control flow).
- A copyable target shape, or code that is mostly new: the whole block.

Keep only the calls, files, props, states, and boundaries that answer the reviewer's question.

## Evidence

Show before and after. Screenshots are best when the change is visual and the environment allows them. Execution evidence is next: test results or console output. Show the exact test that now fails and passes, in pseudocode.

## Merge Danger

Say whether the door is one-way or two-way. Two-way changes are cheap to roll back, so they carry less risk. Destructive actions and hard-to-reverse decisions are one-way. Blast radius is the scope of what could break: layout shift, consumer breakage, mobile responsiveness, and so on. Consider every possibility.
