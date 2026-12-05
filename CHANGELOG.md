# Changelog

## 1.0.0

First complete release.

- One router skill (`skill/czx`) with 17 branches and 9 references. It routes from the prompt without being named and keeps replies short.
- Installers for Claude Code, opencode, pi, Hermes Agent, and a universal `~/.agents/skills` folder, with a guided menu (`install.sh`).
- Optional always-load reminder per tool: Claude Code SessionStart hook, opencode instructions entry, pi `AGENTS.md` block, Hermes `SOUL.md` block.
- Optional Claude Code git guardrails hook.
- herdr support for coordinating several harnesses.
- `--doctor` checks every install. `--update` refreshes installed skills. `--uninstall` removes everything czx added and restores edited files byte for byte.
- Claude Code plugin and marketplace manifests, and a pi package manifest.
- `tests/run.sh` sandboxed test suite, `evals/lint.sh` static checks, trigger and output evals.
