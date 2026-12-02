# wizard

Goal: turn a manual procedure only a human can do into a bash script that walks them through it. Use it for provisioning infrastructure, setting up credentials or CI secrets, walking an unfamiliar third-party dashboard, or a one-off migration or cutover. Skip it for any step you can do yourself.

`scripts/wizard.template.sh` already provides the experience: stage-by-stage progress, confirmation gates, cross-platform URL opening (WSL included), hidden secret entry, idempotent `.env` upserts, `gh secret` and `gh variable` writes, and a closing summary. Author only the stages. Never edit the library above the `STAGES` marker. The template's own comments stay as they are, and you add none.

A wizard is ephemeral by default: built for one run, kept in a scratch path or `scripts/`, deleted when the job is done. Commit it only when the user wants a repeatable setup path, and link it from the README.

## Steps

1. **Scope the procedure.** Read the repo first: `.env`, `.env.example`, `README`, `docker-compose*`, framework config, and `.github/workflows/*` (every `secrets.*` and `vars.*` reference is a value to produce). For a migration, read the current state, the target state, and the irreversible actions between. Show the ordered stage list and the values each yields, and let the user add, drop, or reorder. Done when every stage is named, and each captured value has a source, a destination (`.env`, a secret, both, or nowhere), and a secret or public flag.
2. **Map each stage's path** as exact human instructions: URL, clicks, where the value appears, which variable it fills ("Dashboard, Developers, API keys, Reveal test key, copy"). Where you do not know the current UI or command, say so and check the docs. Never invent steps. Done when a stranger could follow each stage.
3. **Author the wizard.** Copy the template to the target path. Replace the example with one `stage` per step in dependency order, using the helpers (`stage`, `say`, `step`, `open_url`, `ask`, `ask_secret`, `write_env`, `set_secret`, `set_var`, `pause`, `confirm`). Set `TOTAL_STAGES`. Open the URL before asking for its value. Use `ask_secret` for anything secret. `write_env` every persisted value. `set_secret` only what CI needs. `confirm` before any irreversible action. Keep each stage to one focused task, since each stage clears the screen.
4. **Verify and hand off.** Run `bash -n`, and `shellcheck` if present, then `chmod +x`. Do not run it end to end, because it opens browsers and blocks on input. Trace it instead: every value from step 1 lands where step 1 said, and every `set_secret` name exactly matches a `secrets.*` reference in CI. Tell the user how to run it.
