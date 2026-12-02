#!/usr/bin/env bash
input="$(cat)"
command="$(printf '%s' "$input" | jq -r '.tool_input.command // empty')"
[ -n "$command" ] || exit 0
if printf '%s' "$command" | grep -qE '(^|[;&|(])[[:space:]]*git([[:space:]]+-[^[:space:]]+([[:space:]]+[^[:space:]-][^[:space:]]*)?)*[[:space:]]+(push|reset --hard|clean -[a-zA-Z]*f[a-zA-Z]*|branch -D|checkout \.|restore \.)([[:space:]]|$)'; then
  echo "BLOCKED by czx guardrails: $command. Ask the user to run it themselves." >&2
  exit 2
fi
exit 0
