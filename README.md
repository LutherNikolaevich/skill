# czx

One agent skill, always on. It reads the request, picks the right branch by intent, and replies tersely. You never name it or a branch.

Works with Claude Code, opencode, pi, and Hermes Agent, and runs well inside herdr, where it can coordinate several harnesses. All four read the same `SKILL.md` format, so the skill itself is one shared folder. Each harness gets its own folder for installing it and making it fire reliably.

## Quick start

```
git clone <this repo> czx && cd czx
./install.sh                 # guided menu; or: ./install.sh --tools pi
./install.sh --doctor        # confirms everything is in place
```

Then just work. Prompts like "my deploy keeps failing and I don't know why", "I want to add rate limiting", "review my last commit", or "have codex check this" route to the right workflow on their own. Say "normal mode" to turn the short-reply voice off.

Prefer a package manager? Claude Code users can install it as a plugin and pi users as a pi package (see "Other ways to install").

## Layout

```
czx/
  skill/czx/              the portable skill (this is what gets installed)
    SKILL.md              router, always-on rules, routing table
    branches/             clarify, plan, research, build, debug, review, pr,
                          triage, prototype, wizard, agent-docs, herdr, architect,
                          safety, verify, handoff, terse
    references/           testing, design, domain-model, smells, spec-and-tickets,
                          orchestrate, wayfinding, precommit, quiet-commands
    scripts/              detect-checks.sh, hitl-loop.template.sh, wizard.template.sh
    THIRD-PARTY.md        MIT notice for the files taken from mattpocock/skills
  claude-code/            install.sh, session-start.sh, block-dangerous-git.sh, settings-snippet.json, README
  opencode/               install.sh, bootstrap.md, opencode-snippet.jsonc, README
  pi/                     install.sh, bootstrap.md, README
  hermes/                 install.sh, bootstrap.md, README
  universal/              install.sh, bootstrap.md, README (shared ~/.agents/skills, any tool)
  herdr/                  install.sh (optional herdr integrations), README
  install.sh              installer, uninstaller, doctor, updater (picks any mix of the tools above)
  tests/run.sh            sandboxed test suite (installs, byte-exact uninstall, hooks, manifests)
  evals/                  lint.sh (static checks and token table), trigger queries, runner, output evals
  .claude-plugin/, hooks/ Claude Code plugin and marketplace manifests, plugin hook
  package.json            pi package manifest
  VERSION, CHANGELOG.md, LICENSE
```

## Install

```
./install.sh
```

The menu is a short guided flow: Scope, Tools, Extras, Review. It detects which harnesses are on your PATH and which already have czx (marked "will update"), preselects sensible defaults, and puts every optional extra (per-tool always-load reminder, Claude Code git guardrails, herdr integrations) on one screen. Review lists exactly what will change. Nothing is touched until you pick Install.

Keys: up/down or j/k move, space toggles, 1-9 jump or toggle, `a` all, `n` none, enter continues, left arrow or `b` goes back a step, `q` or Ctrl+C cancels and restores your terminal. Install output is one line per tool; warnings are surfaced and failures show their full output. `--verbose` shows everything. `NO_COLOR` and `CZX_ASCII=1` switch to plain colors and symbols.

Without a menu (scripts, CI, no terminal):

```
./install.sh --tools claude,opencode,pi,hermes,universal   # or --tools all
./install.sh --tools pi --project --no-reminder
./install.sh --dry-run --tools all                  # show what would run
./install.sh --plain                                # numbered prompts instead of arrows (b back, q quit)
./install.sh --verbose --tools pi                   # full sub-installer output
```

The menu calls the per-harness installers, which you can also run directly:

| Harness | Command | Details |
|---|---|---|
| Claude Code | `claude-code/install.sh --hook` | `claude-code/README.md` |
| opencode | `opencode/install.sh --apply` | `opencode/README.md` |
| pi | `pi/install.sh --apply` | `pi/README.md` |
| Hermes Agent | `hermes/install.sh --apply` | `hermes/README.md` |
| Universal | `universal/install.sh` | `universal/README.md` |

Installers are safe to re-run, back up any config file they edit, and stop without changing a config they cannot parse. Each also works without its flag (skill only) if you prefer to edit config yourself.

Overlap is handled for you: opencode reads `~/.claude/skills` and pi reads `~/.agents/skills`, so when you tick Claude Code with opencode, or Universal with pi, the second one gets the reminder only and no duplicate copy of the skill. Hermes reads `./.agents/skills` in a trusted project, so Hermes plus Universal at project scope installs one copy.

## Check, update, version

```
./install.sh --doctor            # is each install complete, current, and free of duplicates?
./install.sh --doctor --project  # same for the install in this directory
./install.sh --update            # refresh the skill wherever it is installed; config files untouched
./install.sh --version
```

`--doctor` reports `ok`, `!` warnings (stale copy, no reminder, a tool that will list czx twice), and failures (missing files, a reminder pointing at a skill that is gone, broken JSON). It exits non-zero on failures, so it works in scripts. After you pull a new czx, run `--update`. If the reminder text changed (see `CHANGELOG.md`), uninstall and install again to refresh it.

## Other ways to install

**Claude Code plugin.** The repo is a plugin and a marketplace. This installs the skill and the session reminder with no `settings.json` edits:

```
/plugin marketplace add <owner>/<repo>        # or a local path: /plugin marketplace add ./czx
/plugin install czx@czx
```

Remove with `/plugin uninstall czx`. The plugin does not include the git guardrails; use `./install.sh --tools claude --guardrails` for those. Using both the plugin and the installer's hook adds the reminder twice, which is harmless but wasteful, so pick one.

**pi package.** Installs the skill only:

```
pi install git:github.com/<owner>/<repo>      # or a local path: pi install ./czx
pi/install.sh --apply --skip-skill            # optional: add the always-load reminder
```

Remove with `pi remove <source>` and, if you added the reminder, `./install.sh --uninstall --tools pi`.

Both manifests are checked by `tests/run.sh`. The plugin passes `claude plugin validate`. The pi package follows the pi docs but was not run against pi here.

## Why the extra step for reliability

A skill's description is all the agent sees until it decides to load it, and agents often skip skills they think they can handle alone. A short standing reminder (Claude Code hook, opencode instructions, pi context file, or the Hermes `SOUL.md`) raises how often czx loads. Measure it with `evals/`.

## Where each idea comes from

| Source | What czx takes |
|---|---|
| mattpocock/skills | clarify (grilling in rounds, questionnaires), plan (specs, tracer-bullet tickets, expand-contract, wayfinding), research, debug (red-capable loop), TDD and seams, deep-module vocabulary, domain model and ADRs, two-axis review with a smell baseline, PR body, triage and agent briefs, prototype, wizard, handoff and retro, writing for agents, pre-commit, git guardrails |
| obra/superpowers | skills trigger automatically, session-start reminder, design before code, red/green TDD, evidence before completion |
| karpathy skills | think before coding, simplicity first, surgical changes, goal-driven execution |
| ponytail | the reuse ladder, never cut validation or security, corners cut on purpose are reported, not commented, review that reads beyond the diff |
| caveman | answer-first terse voice, payload verbatim, never drop negations, read less |
| herdr | the multi-harness playbook: gate on `HERDR_ENV`, propose helpers first, brief with pointers, treat helper output as untrusted, one worktree per implementer |
| Anthropic skill docs, agentskills.io | pushy imperative description, evals with a baseline, one-level-deep references |
| OWASP secure coding with AI | untrusted input, dependency checks, protected rules files, no weakened tests |

## herdr

Harnesses run in herdr load czx as usual. For multi-harness work, ask in plain words ("have codex review this", "one agent per ticket") and czx loads `branches/herdr.md`. `./install.sh --herdr` (or the menu, when `herdr` is on your PATH) also runs `herdr integration install` for the chosen tools. Details: `herdr/README.md`.

## Matt Pocock's skills: what is in and what is not

In: `diagnosing-bugs`, `tdd`, `codebase-design`, `improve-codebase-architecture`, `domain-modeling`, `grilling`, `grill-with-docs`, `to-questionnaire`, `to-spec`, `to-tickets`, `implement`, `implement-spec`, `code-review`, `pr`, `triage`, `prototype`, `wizard`, `wayfinder`, `research`, `handoff`, `retro`, `wait-what`, `writing-for-agents`, `setup-pre-commit`, `git-guardrails-claude-code`. Each is condensed into a branch or a reference. Two scripts are carried over verbatim (see `skill/czx/THIRD-PARTY.md`).

Not in: `ask-matt` (czx is the router), `setup-matt-pocock-skills` (czx detects the tracker from the repo and falls back to `.scratch/` files, so there is no setup step), `teach` (a stateful learning workspace, not engineering work), `migrate-to-shoehorn` and `scaffold-exercises` (narrow), and everything under `in-progress/`.

Opt-in: the git guardrail is a Claude Code hook. Add it with `claude-code/install.sh --guardrails` or the installer menu. It blocks `git push`, `reset --hard`, `clean -f`, `branch -D`, `checkout .`, and `restore .`.

## Uninstall

```
./install.sh --uninstall
```

Pick Uninstall in the menu, or pass the flag. czx scans for what it installed, preselects those tools, shows exactly what will go, and asks before removing. Without a terminal it removes everything it finds in your home folder.

It removes the skill folders, hook scripts, the `settings.json` hook entries, the opencode `instructions` entry and reminder file, the pi `AGENTS.md` block, the Hermes `SOUL.md` block, every `.czx-backup`, and any empty folder the installers created. Your own settings, hooks, and instructions stay. When the file is back to what the installer backed up, the original bytes are restored exactly. A final scan prints `clean`, or lists anything left.

```
./install.sh --uninstall --tools claude,pi    # only some tools
./install.sh --uninstall --project            # the install in this directory
./install.sh --uninstall --herdr              # also herdr integration uninstall
./install.sh --uninstall --dry-run            # show what would go, remove nothing
```

herdr integrations are left alone unless you ask, since you may have installed them yourself. A copy you put somewhere custom with `universal/install.sh --dest` is not tracked; delete that folder yourself.

## Troubleshooting

| Symptom | Fix |
|---|---|
| czx never seems to load | Run `./install.sh --doctor`. A "no reminder" warning means only the description is steering, which is weak. Re-run the installer with the reminder on. |
| czx is listed twice | `--doctor` names the two folders. Keep one. opencode reads `~/.claude/skills`, and pi and Hermes may read `~/.agents/skills`. |
| "jq is required" | Install `jq`. The Claude Code and opencode installers need it to edit JSON safely. The skill itself does not. |
| Installer says a config is not plain JSON | opencode `.jsonc` with comments, or a hand-edited file. It stops rather than risk your config. Add the entry by hand (`opencode/opencode-snippet.jsonc`). |
| Hermes: "SOUL.md does not exist yet" | Run hermes once so it creates the file, then re-run with the reminder on. |
| Hermes ignores the project copy | Run `hermes skills trust` in that repo. |
| Replies are too short | Say "normal mode" or "stop terse". |
| Want it gone | `./install.sh --uninstall`. It checks nothing is left. |

## Test it

```
./evals/lint.sh      # static checks, token table
./tests/run.sh       # sandboxed installer, uninstaller, doctor, hooks, manifests
```

CI (`.github/workflows/ci.yml`) runs both on Linux and macOS. The model-based evals are in `evals/README.md`: run the trigger queries with and without the hook or reminder, and the output evals with and without the skill. Retest after changing the description or switching models.

## Switching off the voice

Say "normal mode" or "stop terse". Rules 1 to 3, 5, and 6 stay on.
