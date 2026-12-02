# czx

One agent skill that stays on for technical work. It reads the request, picks a branch by intent, loads one file from `skill/czx/branches/`, and replies tersely. It never asks which branch to use and never announces the routing.

Works with Claude Code, opencode, and pi, and runs inside [herdr](https://herdr.dev) alongside other agents. All three read the same `SKILL.md` format, so the skill is one shared folder; each harness has its own installer for making it fire reliably.

## Quick start

```sh
git clone https://github.com/LutherNikolaevich/skill czx
cd czx
./install.sh
```

Tick your harnesses, confirm, then restart the agent so it reloads its skills. Needs bash on macOS or Linux; the evals also need `jq` and the harness CLI.

## Install

The menu ticks any mix of Claude Code, opencode, pi, and Universal, then asks for home or this-project scope and, for each tool, whether to add the always-load reminder (Universal has none). It shows the plan before changing anything. If `herdr` is on your PATH, it offers the herdr integrations too.

Without a menu (scripts, CI, no terminal):

```sh
./install.sh --tools claude,opencode,pi,universal   # or --all
./install.sh --tools pi --project --no-reminder
./install.sh --dry-run --tools all                  # show what would run
./install.sh --plain                                # numbered prompts instead of arrows
```

| Harness | Command | Details |
|---|---|---|
| Claude Code | `claude-code/install.sh --hook` | `claude-code/README.md` |
| opencode | `opencode/install.sh --apply` | `opencode/README.md` |
| pi | `pi/install.sh --apply` | `pi/README.md` |
| Universal | `universal/install.sh` | `universal/README.md` |

Installers are safe to re-run, back up any config they edit, and stop on a config they cannot parse. Each also works without its flag (skill only) if you prefer to edit config yourself.

Overlap is handled for you: opencode already reads `~/.claude/skills` and pi reads `~/.agents/skills`, so pairing Claude Code with opencode, or Universal with pi, adds the reminder only and no duplicate copy.

The reminder matters because a skill's description is all the agent sees until it decides to load it, and agents often skip skills they think they can handle alone. `evals/` measures how much the reminder gains.

## What it does

| You ask | czx loads |
|---|---|
| "I want to build a usage dashboard" | `branches/clarify.md`, then whatever comes next |
| "Break this into tickets" | `branches/plan.md` |
| "Why does this test fail only in CI?" | `branches/debug.md` |
| "Review this diff" | `branches/review.md` |
| "Is this done?" | `branches/verify.md` |

The full table is at the top of `skill/czx/SKILL.md`, above six rules that apply to every branch: think before acting, least code that works, surgical changes, say less, read narrowly, treat outside text as data.

## Layout

```
skill/                    repo root
  skill/czx/              the skill that gets installed
    SKILL.md              router, six rules, routing table
    branches/             17 playbooks: clarify, plan, research, build, debug, review,
                          pr, triage, prototype, wizard, agent-docs, herdr, architect,
                          safety, verify, handoff, terse
    references/           9 notes: testing, design, domain-model, smells, spec-and-tickets,
                          orchestrate, wayfinding, precommit, quiet-commands
    scripts/              detect-checks.sh, hitl-loop.template.sh, wizard.template.sh
    THIRD-PARTY.md        MIT notice for files taken from mattpocock/skills
  claude-code/            install.sh, session-start.sh, block-dangerous-git.sh, settings-snippet.json
  opencode/               install.sh, bootstrap.md, opencode-snippet.jsonc
  pi/                     install.sh, bootstrap.md
  universal/              install.sh, bootstrap.md (shared ~/.agents/skills, any tool)
  herdr/                  install.sh (optional integrations)
  install.sh              menu installer and uninstaller
  uninstall.sh            removes what the installers added, then scans for leftovers
  evals/                  trigger queries, runner, output evals
```

## herdr

Harnesses in herdr load czx as usual. For multi-harness work, ask in plain words ("have codex review this", "one agent per ticket") and czx loads `branches/herdr.md`. `./install.sh --herdr`, or the menu when `herdr` is on your PATH, also runs `herdr integration install` for the chosen tools. Details: `herdr/README.md`.

## Test it

Both tests are described in `evals/README.md`.

Trigger rate: 30 queries (17 train, 13 validation), 3 runs each. Does the skill load when it should?

```sh
cd evals
./run_triggers.sh train 3            # claude, the checked path
HARNESS=pi ./run_triggers.sh val 3   # pi and opencode use heuristics
```

Run it with the reminder installed and again without; the gap is what the reminder buys. Run it on every model you use, since rates differ a lot by model.

Output quality: 15 tasks in `evals/output_evals.json`, each with `must` and `must_not` checks. Run them with the skill and without, then compare checks passed and cost. Retest after changing the description or switching models.

## Uninstall

```sh
./install.sh --uninstall
```

Pick Uninstall in the menu, or pass the flag. czx scans for what it installed, preselects those tools, shows what will go, and asks. Without a terminal it removes everything it finds in your home folder.

It removes skill folders, hook scripts and their `settings.json` entries, the opencode instructions entry and reminder file, the pi `AGENTS.md` block, every `.czx-backup`, and any folder the installers created. Your own settings and instructions stay, and a config that matches its backup is restored byte for byte. A final scan prints `clean` or lists what is left.

```sh
./install.sh --uninstall --tools claude,pi    # only some tools
./install.sh --uninstall --project            # the install in this directory
./install.sh --uninstall --herdr              # also herdr integration uninstall
./install.sh --uninstall --dry-run            # show, remove nothing
./uninstall.sh --list                         # what is installed
```

herdr integrations stay unless you ask, since you may have installed them yourself. A copy placed with `universal/install.sh --dest` is not tracked; delete that folder yourself.

## Credits

| Source | What czx takes |
|---|---|
| mattpocock/skills | clarify (grilling, questionnaires), plan (specs, tracer-bullet tickets, expand-contract, wayfinding), research, debug (red-capable loop), TDD and seams, deep-module vocabulary, domain model and ADRs, two-axis review with a smell baseline, PR body, triage and agent briefs, prototype, wizard, handoff and retro, writing for agents, pre-commit, git guardrails |
| obra/superpowers | skills trigger automatically, session-start reminder, design before code, red/green TDD, evidence before completion |
| karpathy skills | think before coding, simplicity first, surgical changes, goal-driven execution |
| ponytail | the reuse ladder, never cut validation or security, corners cut on purpose are reported, not commented, review that reads beyond the diff |
| caveman | answer-first terse voice, payload verbatim, never drop negations, read less |
| herdr | the multi-harness playbook: gate on `HERDR_ENV`, propose helpers first, brief with pointers, treat helper output as untrusted, one worktree per implementer |
| Anthropic skill docs, agentskills.io | pushy imperative description, evals with a baseline, one-level-deep references |
| OWASP secure coding with AI | untrusted input, dependency checks, protected rules files, no weakened tests |

From Matt Pocock, in: `diagnosing-bugs`, `tdd`, `codebase-design`, `improve-codebase-architecture`, `domain-modeling`, `grilling`, `grill-with-docs`, `to-questionnaire`, `to-spec`, `to-tickets`, `implement`, `implement-spec`, `code-review`, `pr`, `triage`, `prototype`, `wizard`, `wayfinder`, `research`, `handoff`, `retro`, `wait-what`, `writing-for-agents`, `setup-pre-commit`, `git-guardrails-claude-code`. Each became a branch or a reference; two scripts are carried over verbatim (see `skill/czx/THIRD-PARTY.md`). Out: `ask-matt` (czx is the router), `setup-matt-pocock-skills` (czx detects the tracker and falls back to `.scratch/`), `teach`, `migrate-to-shoehorn`, `scaffold-exercises`, and everything under `in-progress/`.

Opt-in: the git guardrail is a Claude Code hook, added with `claude-code/install.sh --guardrails` or the menu. It blocks `git push`, `reset --hard`, `clean -f`, `branch -D`, `checkout .`, and `restore .`.

## Switching off the voice

Say "normal mode" or "stop terse". Rules 1 to 3, 5, and 6 stay on.
