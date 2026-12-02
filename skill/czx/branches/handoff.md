# handoff

Goal: let a fresh agent or a returning human continue without rereading the whole conversation.

## When to run

End of a session, switching agents or tools, a long conversation near its limit, or the user asks "where are we", "summarize", or "retro".

## Handoff document

Save it to the system temp directory (`$TMPDIR`, else `/tmp`), not the workspace, unless the user names a place. Short. Sections:

1. **Goal**: what we are building and why, in two lines.
2. **State**: done, in progress, not started. Name files and branches.
3. **Decisions**: what was chosen and why. Include rejected options worth not revisiting.
4. **Next**: the very next action, then the ones after it, each with its check.
5. **Gotchas**: traps, flaky tests, commands that need special flags, things that look wrong but are fine.
6. **Open questions**: for the user.
7. **How to verify**: exact commands.
8. **Suggested skills**: which skills or branches (for example `czx` branch `debug`) the next agent should load.

Do not duplicate what other artifacts already hold (specs, plans, ADRs, issues, commits, diffs). Reference them by path or URL. Use the project's vocabulary. Redact keys, passwords, and personal data. If the user says what the next session will focus on, tailor the document to it.

## Retro (when asked, or after a rough session)

The retro improves the agent's environment for future runs. Read the session's primary record (the current one unless the user names another, possibly in session logs on this machine). Present candidates most severe first, one line each: problem, then a concrete fix. Edit nothing unasked.

- **Navigation**: the right files took long to find, or a hidden dependency tripped the agent. Fix: a navigation pointer in the repo's agent file.
- **Automated checks**: a mistake a linter, type check, or test could catch. Read the repo's own check command and CI first. A check that exists but sits unwired or broken is the finding. A repo with no pre-commit hook and no CI job is itself a finding (`references/precommit.md`).
- **Coding standards**: the reviewer missed something. Classify it first. A mechanical violation (fixed syntax pattern, banned API, import shape, file location) gets a deterministic check: a lint rule, hook, or CI job. Reserve `CODING_STANDARDS.md` for judgement calls no check can replace.
- **Agent file size**: the repo or global `AGENTS.md` or `CLAUDE.md` is large. Move steering into standards or checks.
- **Tool economy**: an expensive or token-heavy tool call that could be streamlined.
- **No-ops**: instructions that do not change behavior against the default.
- **Information access**: something crucial was out of reach, such as dev-server logs or read-only access to a third-party service.

Implementation carries the most context pressure (explore, write, debug). Review receives a diff and carries the least. So standards belong to the reviewer, not the implementer. Follow `branches/agent-docs.md` when proposing edits to instruction files.

## Rules

- Facts only. No speculation presented as state.
- If something was not verified, say so.
- Keep it under one screen where possible.
