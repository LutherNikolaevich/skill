#!/usr/bin/env bash
# Claude Code SessionStart hook: tells the agent to load the czx skill on technical tasks.
# Static text only. No network, no file reads.
cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"czx is installed. Before replying to or acting on any technical task (build, change, fix, debug, review, plan, design, or explain code or a system), load the czx skill with the Skill tool, even if the request is short or the user does not mention it. Do not announce it. Skip it for non-technical chat."}}
JSON
