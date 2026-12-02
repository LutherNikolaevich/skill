# quiet commands

Detail for rule 5 (read narrowly). Prefer the quieter form first. Go wide only when the quiet form did not answer the question.

## Swaps

| Instead of | Use |
|---|---|
| `git status` | `git status -sb` |
| `git diff` | `git diff --stat`, then `git diff -- <file>` for the files that matter |
| `git log` | `git log --oneline -n 10` |
| `git show <sha>` | `git show --stat <sha>`, then one file |
| `ls -R`, `find .` | `rg --files -g '<glob>' \| head -30`, or `ls <dir>` |
| `cat <big file>` | read a line range, or `grep -n '<term>' <file>` first |
| `grep -r <term> .` | `rg -n '<term>' <dir> \| head -30` (skip `node_modules`, `dist`, `.git`, lockfiles) |
| full test run | the test runner's quiet flag (`pytest -q --tb=short`), then read the summary |
| long build or install log | `<cmd> 2>&1 \| tail -30` |
| `docker logs <c>` | `docker logs --tail 50 <c>` |
| `npm ls`, `pip list` | `npm ls --depth=0`, or `pip show <pkg>` |

## Never read into context

Lockfiles, minified or generated files, build output, `node_modules`, vendored code, binary files, large JSON or CSV dumps. For data files, look at the first rows or the schema: `head -n 5 <file>`, `jq 'keys' <file>`.

## When filtering goes wrong

- A pipe hides the exit code. After `cmd | tail`, check the real result, or run with `set -o pipefail`. Do not report a pass from trimmed output alone.
- `tail` shows the end, but a stack trace's cause can be at the top. If the cause is not in what you saw, filter for it: `grep -nE 'Error|FAIL|panic|Traceback' | head -20`.
- If two quiet reads did not explain the problem, read the full output once, scoped to the failing file or test. Do not keep guessing from fragments.
- Say in the report when you worked from trimmed output.

## Not applicable

Safety-relevant reads (a diff you are reviewing for security, a config that controls permissions) are read in full. Rule 5 saves tokens, not attention.
