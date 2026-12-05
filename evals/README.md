# czx evals

Two kinds of test. Run both after any change to the description, a branch, or the model you use.

## 1. Does it trigger? (`trigger_queries.json`)

30 queries: 17 should fire, 13 should not. Half the positives are reworded so they do not use the skill's own words. The negatives include near-misses that share technical words but are writing or career tasks.

Split: 17 train, 13 validation. Tune the description using train failures only. Judge it on validation.

```
./run_triggers.sh train 3     # 3 runs per query, train split
./run_triggers.sh val 3
```

- A query passes if its trigger rate is above 0.5 (should fire) or below 0.5 (should not).
- Fix failures by finding the general category the query represents. Do not paste keywords from failed queries into the description.
- Keep the description under 1,024 characters. About five rounds is enough. Pick the round with the best validation pass rate, which may not be the last.
- Run it once with the hook (Claude Code) or reminder (opencode, pi) installed and once without. The gap is what the hook buys you.
- Run it on every model you use. Results differ a lot by model.

The runner needs `jq` and a CLI. It makes queries x runs model calls.

- Claude Code (default): `HARNESS=claude ./run_triggers.sh val 3`. It reads the CLI's event stream for a `Skill` call naming czx. Checked against real output.
- opencode: `HARNESS=opencode ./run_triggers.sh val 3`. Untested heuristic, because opencode was not available when this was written. If every query reports 0 triggers, run `DEBUG_RAW=1 HARNESS=opencode ./run_triggers.sh val` to see the raw output, then adjust `check_opencode()` in the script.
- pi: `HARNESS=pi ./run_triggers.sh val 3`. Also an untested heuristic (it looks for pi reading `czx/SKILL.md`). Same `DEBUG_RAW=1` fix, in `check_pi()`. If it reports a trigger on every query, pi is probably echoing the skills list, so match the read tool call instead.
- Hermes Agent has no runner here: its one-shot CLI output format is not documented well enough to parse. Check it by hand with the trigger queries.
- The skill must be installed first (see `../claude-code/`, `../opencode/`, `../pi/`, or `../hermes/`).

## 2. Is the output better? (`output_evals.json`)

Fifteen tasks, each with `must` and `must_not` checks.

1. Run each prompt on a small fixture that matches `setup`, once without the skill and once with it. To remove the skill, move the folder out of the skills directory.
2. Score every check as pass or fail. Count checks passed, lines changed outside the request, tests added, and output tokens.
3. Record both runs in `results/` (one file per date). The skill earns its place only if the with-skill run passes more checks at similar or lower cost.
4. Add a new eval each time you see a real failure the skill should have prevented.

Do not trust a single run. Use at least three per task and compare averages.
