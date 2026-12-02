# czx for Claude Code

The skill is in `../skill/czx`. This folder adds the Claude Code parts: an installer and a SessionStart hook.

## Install

```
./install.sh --hook
```

- Skill goes to `~/.claude/skills/czx`.
- `--hook` copies `session-start.sh` to `~/.claude/hooks/czx-session-start.sh` and adds one `SessionStart` entry to `~/.claude/settings.json`. The old file is saved as `settings.json.czx-backup`. Needs `jq`. Running it again does not add a second entry.
- Without `--hook` only the skill is installed. That works, but the description alone fires on a minority of reworded requests.
- `--guardrails` copies `block-dangerous-git.sh` to `~/.claude/hooks/czx-block-dangerous-git.sh` and adds one `PreToolUse` Bash entry. It blocks `git push`, `reset --hard`, `clean -f`, `branch -D`, `checkout .`, and `restore .`, and tells Claude to ask you to run them. Off by default. Needs `jq`.
- `--project` installs the skill into `./.claude/skills/czx` for one repo (no hook).
- Restart Claude Code afterwards.

Manual install: copy `../skill/czx` to `~/.claude/skills/czx`, copy `session-start.sh` to `~/.claude/hooks/czx-session-start.sh` (executable), and merge `settings-snippet.json` into `~/.claude/settings.json`.

## What the hook does

Prints one static paragraph (about 300 characters) at session start, resume, `/clear`, and compaction: load czx before any technical task. It reads no files and makes no network calls. Read `session-start.sh` before installing.

## Remove

Run `../install.sh --uninstall --tools claude` (add `--project` for a project install). It removes everything this folder's installer added and checks nothing is left behind. By hand:

Delete `~/.claude/skills/czx`, `~/.claude/hooks/czx-session-start.sh`, and `~/.claude/hooks/czx-block-dangerous-git.sh`. Remove the `SessionStart` entry that mentions `czx-session-start` and the `PreToolUse` entry that mentions `czx-block-dangerous-git` from `settings.json`.

## Note for opencode users

opencode also reads `~/.claude/skills`. If you installed here, you already have the skill in opencode. Do not install it a second time into opencode's own folder.
