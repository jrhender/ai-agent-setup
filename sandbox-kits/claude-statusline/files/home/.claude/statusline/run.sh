#!/usr/bin/env bash
# Status line entry point inside a Docker Sandbox.
#
# The built-in v3 `claude` kit points statusLine at `sbx-claude-hook claude-status`,
# which forwards the session JSON to the Docker Desktop app's status bar and prints
# nothing. Claude Code allows only one statusLine command, so replacing it outright
# would silence the desktop app's session view. Instead we tee the same JSON to that
# hook (when present, in the background, output discarded) and render the vendored
# ClaudeCodeStatusLine script in the terminal.
input=$(cat)

hook=/usr/local/bin/sbx-claude-hook
if [ -x "$hook" ]; then
  printf '%s' "$input" | "$hook" claude-status >/dev/null 2>&1 &
fi

printf '%s' "$input" | bash "$HOME/.claude/statusline/statusline.sh"
