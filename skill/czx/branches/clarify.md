# clarify

Goal: reach a shared understanding with the user before any work starts. Misalignment is the most expensive bug.

## When to run

- The request names an outcome but not the shape ("add auth", "make it faster", "build a dashboard").
- Two or more readings would produce different work.
- A design has branches nobody has decided.
- The user is thinking aloud and wants a sounding board.

Skip it for small, clear, reversible tasks.

## How

1. **Find facts yourself.** Read the code, docs, and existing terms first. Look up anything the environment can tell you. Ask the user only for decisions, never for facts you could look up.
2. **Map the design tree.** Every decision branches into the decisions that hang off it. The **frontier** is every decision whose prerequisites are settled.
3. **Ask the whole frontier in one round.** Number each question, give your recommended answer, and word it so "yes" accepts that answer. At most four per round. A question that depends on another open one waits for a later round.

   ```
   Q1 - Storage: local file or database? Recommend a local file; no sync is needed yet. Yes?
   Q2 - Users: one user, or accounts? Recommend one user for v1. Yes?
   ```

4. **Recompute the frontier** after each answer and ask the next round.
5. **Use the project's words.** Pin down fuzzy or doubled terms, then reuse the pinned term. When a term or a hard-to-reverse decision settles, record it as `domain-model.md` describes.
6. **Stress-test** with one concrete edge case when a decision feels too easy.
7. **Offer two or three approaches** with trade-offs when the choice is real. Lead with the one you recommend.
8. **Play it back** in a few short sentences and wait for a yes or a correction. Take no action on it until the user confirms.

## When the answer lives with someone else

If the user cannot answer alone, write a questionnaire for that person. Ask the user only about the send: who it goes to, and what decisions or facts they need back. Then write a Markdown file with a purpose line, a short context paragraph, how to answer (partial answers and "I don't know" are useful), questions grouped by theme and ordered most important first, each one idea with an answer stub and a one-line "why this matters" only where it could be misread, and a closing "Anything else?". Report the path.

## Stop conditions

The session is done when the frontier is empty: every branch visited, nothing silently assumed. Stop earlier when what remains is cheap to change later. Say what you are assuming and move on.

## Output

A short confirmed summary: goal, constraints, decisions made, open items. Then continue into `plan.md` or `build.md`.
