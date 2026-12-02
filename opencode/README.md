# czx for opencode

The skill is in `../skill/czx`. This folder adds the opencode parts: an installer and a short reminder that makes the agent load it.

## Install

```
./install.sh --apply
```

- Skill goes to `~/.config/opencode/skills/czx`.
- The reminder (`bootstrap.md`) is copied to `~/.config/opencode/czx-bootstrap.md`.
- `--apply` adds that file to `instructions` in `~/.config/opencode/opencode.json` (backup: `opencode.json.czx-backup`). Needs `jq` and a plain-JSON config. If your config has comments, the script stops without changing it and tells you the line to add.
- Without `--apply` the script prints the line to add and leaves your config alone.
- `--project` installs the skill to `./.opencode/skills/czx` for one repo. Put `bootstrap.md` into that repo's `AGENTS.md`.
- Restart opencode afterwards.

Manual install: copy `../skill/czx` to `~/.config/opencode/skills/czx`, then do one of:
- add `"instructions": ["~/.config/opencode/czx-bootstrap.md"]` to `opencode.json` (see `opencode-snippet.jsonc`), or
- paste `bootstrap.md` into `~/.config/opencode/AGENTS.md`.

## Why no plugin

Claude Code has a SessionStart hook. opencode's documented ways to add standing instructions are `AGENTS.md` and the `instructions` setting, and both work with no code. opencode's plugin docs describe more than one plugin style and do not list hook names, so this folder does not ship plugin code that could not be checked. If you want a plugin later, check the current plugin docs first.

## How it fits together

- opencode lists each skill's name and description to the model and loads the body on demand through its `skill` tool. czx's description is written for that.
- The branch files, `references/`, and `scripts/` are read only when the skill points to them, with paths relative to the skill folder.
- opencode also reads `~/.claude/skills` and `.claude/skills`. If you already installed czx for Claude Code, you have the skill. Skip this installer's skill step, or you may see it listed twice. You still want the reminder from `bootstrap.md`.

## Remove

Run `../install.sh --uninstall --tools opencode` (add `--project` for a project install). It removes everything this folder's installer added and checks nothing is left behind. By hand:

Delete `~/.config/opencode/skills/czx` and `~/.config/opencode/czx-bootstrap.md`, and remove the `instructions` entry.
