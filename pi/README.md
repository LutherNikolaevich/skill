# czx for pi

The skill is in `../skill/czx` and needs no changes for pi: pi reads the same `SKILL.md` format and rules (name, description up to 1,024 characters). This folder adds the pi parts: an installer and a short reminder that makes the agent load it.

## Install

```
./install.sh --apply
```

- Skill goes to `~/.pi/agent/skills/czx`.
- `--apply` adds the reminder from `bootstrap.md` to your global context file in `~/.pi/agent/`. It picks the first of `AGENTS.override.md`, `AGENTS.md`, `AGENTS.MD`, `CLAUDE.md`, `CLAUDE.MD` that exists, and creates `AGENTS.md` if none do. The block is wrapped in `<!-- czx:start -->` and `<!-- czx:end -->`, the old file is saved as `<file>.czx-backup`, and running it again does not add a second copy.
- Without `--apply` it installs the skill only. That works, but the description alone fires on a minority of reworded requests.
- `--project` installs the skill to `./.pi/skills/czx` for one repo. Put `bootstrap.md` into that repo's `AGENTS.md`.
- Run `/reload` in pi, or restart it.
- `PI_CODING_AGENT_DIR` moves the agent directory, as it does for pi.

Manual install: copy `../skill/czx` to `~/.pi/agent/skills/czx` and paste `bootstrap.md` into `~/.pi/agent/AGENTS.md`.

## Why no extension

Pi has extensions, but this folder uses only what the docs spell out: skill folders and context files. Both need no code, so there is nothing to break when pi changes.

## How it fits together

- Pi adds each skill's name, description, and file path to the system prompt, and the model reads `SKILL.md` when the task matches. That is why `bootstrap.md` says to read the skill file and not to call a skill tool.
- The branch files, `references/`, and `scripts/` are read only when the skill points to them, with paths relative to the skill folder.
- Pi also reads `~/.agents/skills` and `.agents/skills`. If czx is already there for another tool, skip the skill step here or you will see a duplicate warning.
- Pi has no built-in sub-agents. The skill only says to use them if available, so nothing breaks.
- To force it for one prompt, type `/skill:czx` first.

## Remove

Run `../install.sh --uninstall --tools pi` (add `--project` for a project install). It removes everything this folder's installer added and checks nothing is left behind. By hand:

Delete `~/.pi/agent/skills/czx`, and delete the block between `<!-- czx:start -->` and `<!-- czx:end -->` from your context file.
