# debug

Goal: find the root cause, fix it, and prove it stays fixed. Guessing is the failure mode.

Skip a phase only with a stated reason. Redact every secret in commands, output, and captured artifacts as `<REDACTED>`. Build loops against environment variables so credentials never appear in what you show.

## 1. Build a feedback loop

This phase is the skill. A tight signal that goes red on this bug makes the cause findable, and nothing else will. Spend disproportionate effort here.

Ways to build one, roughly in order: a failing test at whatever seam reaches the bug; a curl or HTTP script against a dev server; a CLI run on a fixture, diffed against a known-good snapshot; a headless browser script asserting on DOM, console, or network; a replay of a captured request or log; a throwaway harness around one function; a property or fuzz loop for "sometimes wrong"; a bisection harness (`git bisect run`) when it appeared between two states; a differential run of old versus new; and as a last resort `scripts/hitl-loop.template.sh`, which drives a human through the steps and returns captured values.

Then tighten it: faster (cache setup, narrow scope), sharper (assert the exact symptom, not "didn't crash"), more deterministic (pin time, seed randomness, isolate the file system, freeze the network). For flaky bugs, raise the reproduction rate (loop 100 times, add stress, narrow timing windows) until it is debuggable.

**Done when** you can name one command you have already run, with its redacted output, that is:

- **red-capable**: it drives the real bug path and asserts the user's exact symptom;
- **deterministic**: the same verdict every run, or a pinned high rate;
- **fast**: seconds;
- **agent-runnable**: no human, except through the HITL script.

If no such command exists, stop. List what you tried and ask for access to a reproducing environment, a redacted captured artifact (HAR, log, core dump), or permission to add temporary instrumentation. Reading code to build a theory before this command exists is the failure this phase prevents.

## 2. Reproduce and minimise

Run the loop and watch it go red. Confirm it shows the failure the user described, not a nearby one, and capture the exact symptom. Then cut inputs, callers, config, data, and steps one at a time, re-running after each cut. Done when every remaining element is load-bearing: removing any one turns the loop green.

## 3. Hypothesise

Write three to five ranked hypotheses before testing any. Each is falsifiable: "If X is the cause, changing Y makes the bug disappear." A hypothesis with no prediction is a vibe, so sharpen or drop it. Show the ranked list to the user before testing, and proceed on your ranking if they are away.

## 4. Instrument

Each probe maps to one prediction. Change one variable at a time. Prefer a debugger or REPL (one breakpoint beats ten logs), then targeted logs at the boundaries that separate the hypotheses. Tag every debug log with a unique prefix such as `[DEBUG-a4f2]` so cleanup is one grep. Follow the bad value backward to where it first went wrong, not where it crashed.

Performance: measure first. Take a baseline (timing harness, profiler, query plan), then bisect. Never optimize unmeasured.

## 5. Fix and regression test

Write the regression test before the fix, but only at a **correct seam**: one where the test exercises the real bug pattern as it occurs at the call site. If every available seam is too shallow, that is a finding: the architecture prevents locking the bug down. Note it for `architect.md`.

With a correct seam: turn the minimised repro into a failing test (`references/testing.md`), watch it fail, apply the fix, watch it pass, then re-run the phase 1 loop on the original scenario. If you forced the red by mutating code or a fixture, diff against a pristine copy to prove the mutation landed.

Fix the cause, not the symptom. One small change, no drive-by cleanup. If the fix needs a design change, say so and ask first.

If three fixes in a row fail, stop. The model of the problem is wrong. Return to phase 1 and question the assumptions, or ask the user.

## 6. Cleanup (all required)

- The original repro no longer reproduces.
- The regression test passes, or the missing seam is documented.
- Every `[DEBUG-...]` line is removed (grep the prefix).
- Throwaway prototypes are deleted or parked in a clearly marked place.
- The hypothesis that proved correct is in the commit or PR message.

Then follow `verify.md`.

## Report

Root cause in one sentence, the fix, the test that guards it, and what you could not check. Say "not reproduced" when it is, and never claim a fix you did not observe.
