# czx

One agent skill, always on. It reads the request, picks the right branch by intent, and replies tersely. You never name it or a branch.

Works with Claude Code, opencode, and pi, and runs well inside herdr, where it can coordinate several harnesses. All three read the same `SKILL.md` format, so the skill itself is one shared folder. Each harness gets its own folder for installing it and making it fire reliably.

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
  universal/              install.sh, bootstrap.md, README (shared ~/.agents/skills, any tool)
  herdr/                  install.sh (optional herdr integrations), README
  install.sh              interactive installer and uninstaller (picks any mix of the four above)
  uninstall.sh            removes everything the installers add, then scans for leftovers
  evals/                  trigger queries, runner, output evals
```

## Install

```
./install.sh
```

An arrow-key menu lets you tick any mix of Claude Code, opencode, pi, and Universal, then choose home or this-project scope and, for each selected tool, whether to add its always-load reminder (Universal has none). Nothing is changed until you confirm.

Without a menu (scripts, CI, no terminal):

```
./install.sh --tools claude,opencode,pi,universal   # or --tools all
./install.sh --tools pi --project --no-reminder
./install.sh --dry-run --tools all                  # show what would run
./install.sh --plain                                # numbered prompts instead of arrows
```

The menu calls the per-harness installers, which you can also run directly:

| Harness | Command | Details |
|---|---|---|
| Claude Code | `claude-code/install.sh --hook` | `claude-code/README.md` |
| opencode | `opencode/install.sh --apply` | `opencode/README.md` |
| pi | `pi/install.sh --apply` | `pi/README.md` |
| Universal | `universal/install.sh` | `universal/README.md` |

Installers are safe to re-run, back up any config file they edit, and stop without changing a config they cannot parse. Each also works without its flag (skill only) if you prefer to edit config yourself.

Overlap is handled for you: opencode reads `~/.claude/skills` and pi reads `~/.agents/skills`, so when you tick Claude Code with opencode, or Universal with pi, the second one gets the reminder only and no duplicate copy of the skill.

## Why the extra step for reliability

A skill's description is all the agent sees until it decides to load it, and agents often skip skills they think they can handle alone. A short standing reminder (Claude Code hook, opencode instructions, or pi context file) raises how often czx loads. Measure it with `evals/`.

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

It removes the skill folders, hook scripts, the `settings.json` hook entries, the opencode `instructions` entry and reminder file, the pi `AGENTS.md` block, every `.czx-backup`, and any empty folder the installers created. Your own settings, hooks, and instructions stay. When the file is back to what the installer backed up, the original bytes are restored exactly. A final scan prints `clean`, or lists anything left.

```
./install.sh --uninstall --tools claude,pi    # only some tools
./install.sh --uninstall --project            # the install in this directory
./install.sh --uninstall --herdr              # also herdr integration uninstall
./install.sh --uninstall --dry-run            # show, remove nothing
./uninstall.sh --list                         # what is installed
```

herdr integrations are left alone unless you ask, since you may have installed them yourself. A copy you put somewhere custom with `universal/install.sh --dest` is not tracked; delete that folder yourself.

## Test it

See `evals/README.md`. Run the trigger queries with and without the hook or reminder, and the output evals with and without the skill. Retest after changing the description or switching models.

## Switching off the voice

Say "normal mode" or "stop terse". Rules 1 to 3, 5, and 6 stay on.
