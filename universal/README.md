# czx, universal

For any coding agent that reads Agent Skills folders (a directory holding `SKILL.md`), and for the shared `~/.agents/skills` location that several tools scan, including pi.

## Install

```
./install.sh                  # ~/.agents/skills/czx
./install.sh --project        # ./.agents/skills/czx
./install.sh --dest DIR       # DIR/czx, for a tool with its own skills folder
```

## Make it fire

The description alone loads czx on a minority of reworded requests. Paste `bootstrap.md` into the tool's standing-instructions file (`AGENTS.md`, `CLAUDE.md`, or its equivalent). This installer does not edit any config, because the file differs per tool. For Claude Code, opencode, and pi, use their own folders, which do it for you.

## Overlap

Some tools read more than one skills folder. opencode reads `~/.claude/skills`, and pi reads `~/.agents/skills`. Installing czx in two places a tool reads gives a duplicate listing or a warning. The root `install.sh` menu avoids this on its own.

## Remove

Run `../install.sh --uninstall --tools universal` (add `--project` for a project install). It removes everything this folder's installer added and checks nothing is left behind. By hand:

Delete the `czx` folder you installed, and the block you pasted into your instructions file.
