#!/usr/bin/env bash
# Copied from https://github.com/bluefireteam/no-ai-attribution-action (v1.1.0),
# which checks pull requests; keep the patterns in sync with it. Used by
# .githooks/commit-msg, since pushes to main don't go through a pull request.
#
# Reads commit metadata and messages from stdin and fails if a line
# attributes the work to an AI tool. Matching on the addresses that the tools
# use, and only on whole lines, keeps people named Claude and prose that merely
# mentions a tool from being flagged.

set -euo pipefail

trailer_addresses='noreply@anthropic\.com|claude@anthropic\.com'
trailer_addresses+='|noreply@openai\.com|codex@openai\.com'
trailer_addresses+='|cursoragent@cursor\.com|aider@aider\.chat'
trailer_addresses+='|[0-9]+\+copilot@users\.noreply\.github\.com'
trailer_addresses+='|(claude|copilot|copilot-swe-agent|cursor|devin-ai-integration'
trailer_addresses+='|gemini-code-assist|google-labs-jules|chatgpt-codex-connector)'
trailer_addresses+='\[bot\]@users\.noreply\.github\.com'

tools='claude|copilot|chatgpt|codex|gemini|cursor|windsurf|aider|devin'

trailer="^[[:space:]]*[a-z-]+:[^<]*<[^>]*(${trailer_addresses})>"
footer="^[^[:alnum:]]*(generated|created|made|written|authored|built)"
footer+="[[:space:]]+(with|by|using|in)[^[:alnum:]]*(${tools})"
session_link='https://claude\.ai/code/session_[[:alnum:]]'

if matches=$(grep -Ei -e "$trailer" -e "$footer" -e "$session_link"); then
  # The prefix stops the runner from parsing the lines as workflow commands.
  flagged=$(printf '%s\n' "$matches" | sed 's/^/- /')
  message="This commit contains AI attribution. Using AI tools is perfectly fine,
we just don't want the attribution in the git history.

Remove these lines from the commit message or commit author:

$flagged"

  printf '%s\n' "$message" >&2

  if [ "${GITHUB_ACTIONS:-}" = true ]; then
    escaped=${message//'%'/'%25'}
    escaped=${escaped//$'\r'/'%0D'}
    escaped=${escaped//$'\n'/'%0A'}
    echo "::error title=AI attribution found::$escaped"
  fi
  exit 1
fi
