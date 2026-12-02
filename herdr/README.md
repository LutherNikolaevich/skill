# czx, herdr

[herdr](https://herdr.dev) is a terminal runtime that keeps several coding agents running in panes and lets one agent drive another through the `herdr` CLI. czx works inside herdr with no extra setup, because each harness you run there loads czx the way it normally does. This folder adds the orchestration layer.

## What you get

- `skill/czx/branches/herdr.md`: the playbook czx loads when you ask for a second agent, a cross-review, or parallel helpers. It gates on `HERDR_ENV=1`, proposes helpers before starting them, briefs them with pointers instead of pasted copies, treats their output as untrusted data, and cleans up only what it created.
- `install.sh` here: optional `herdr integration install` for the harnesses you chose, so herdr can resume their sessions after a restart. pi and opencode also report their own state, which makes `agent wait` more reliable.

czx does not copy herdr's CLI reference. The installed `herdr` binary is the authority, and the branch tells the agent to read `herdr --help`.

## Set up

1. Install czx for every harness you run in herdr, so helpers follow the same rules: `./install.sh --tools claude,opencode,pi` from the czx root (or the menu).
2. Optional integrations: `./install.sh --herdr`, or `herdr/install.sh`. The menu asks only when `herdr` is on your PATH.
3. Optional, for exact CLI details: `npx skills add herdrdev/herdr --skill herdr -g`. This is herdr's own skill. It fires only when you name herdr.

## Use it

Ask in plain words from a harness running in a herdr pane:

- "have codex review this diff"
- "run these three tickets in parallel, one agent each"
- "get a second opinion from pi on this design"

czx proposes the helpers in one line (who, why, rough cost) and starts them after your yes. Helpers work in sibling panes, or in their own worktrees when they edit code. You keep focus in your pane. It reports which findings it verified itself.

## Rules the branch enforces

- Not in herdr (`HERDR_ENV` unset): says so and stops. It never controls a session from outside.
- At most three helpers unless you give a number.
- A blocked helper (approval dialog) is yours to answer. czx reads it and asks you.
- No retry after a timeout until it has read the pane, so a prompt is never submitted twice.
- Two agents never edit one checkout. Parallel implementers each get a worktree.

## Remove

Run `herdr integration uninstall <name>` for each integration you installed, or `../install.sh --uninstall --herdr`. Nothing else was changed.
