# czx, Hermes Agent

Hermes (Nous Research) reads Agent Skills folders, so the shared `skill/czx` works unchanged.

## Install

```
./install.sh                  # skill to ~/.hermes/skills/czx
./install.sh --apply          # also add the always-load reminder to ~/.hermes/SOUL.md (backed up first)
./install.sh --project        # skill to ./.hermes/skills/czx
```

Or use the root `../install.sh` menu, which handles Hermes with the other tools. Set `HERMES_HOME` if your Hermes home is not `~/.hermes`.

## Make it fire

Hermes lists skill names and descriptions to the model, so the description alone loads czx sometimes. The reminder makes it dependable. Hermes has no global `AGENTS.md`, so the only global always-loaded file is `SOUL.md` (agent identity, injected verbatim). `--apply` appends a marked block to it. If `SOUL.md` does not exist yet the installer leaves it alone and says so, because creating it would replace Hermes' default identity. Run hermes once, then re-run with `--apply`.

If you would rather keep `SOUL.md` for identity only, skip `--apply` and paste `bootstrap.md` into a project `AGENTS.md`. Hermes loads that for the repo.

Branch files load through `skill_view(name="czx", path="branches/<file>.md")`, which `bootstrap.md` tells the agent.

## Project scope

Hermes reads `<repo>/.hermes/skills` and `<repo>/.agents/skills`, but only after you run `hermes skills trust` in the repo. Picking both Hermes and Universal at project scope installs one copy, in `.agents/skills`.

## Overlap

Precedence is project, then `~/.hermes/skills`, then `skills.create_dir`, then `skills.external_dirs` from `~/.hermes/config.yaml`. If you list `~/.agents/skills` there and also install czx for Universal, Hermes hides the second copy and logs a warning. Install one or the other.

## Not verified live

Written from the Hermes docs (skills, context files, hooks). I could not run Hermes here, so confirm once: `/skills list` shows czx, and a technical prompt loads it. The reminder text passes through Hermes' SOUL.md security scan, which I could not test.

## Remove

`../install.sh --uninstall --tools hermes` (add `--project` for a project install). It restores `SOUL.md` byte for byte and checks nothing is left. By hand: delete the `czx` skill folder and the block between `<!-- czx:start -->` and `<!-- czx:end -->` in `SOUL.md`.
