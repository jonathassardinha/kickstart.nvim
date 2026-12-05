#!/bin/sh
# In the current workspace: rename the current tab to "nvim",
# then add "agent", "terminal" and "server" tabs in the same folder.
set -eu
export PATH="$HOME/.homebrew/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

AGENT_CMD="${HERDR_AGENT_CMD:-claude}"   # change to codex, opencode, ...
H="${HERDR_BIN_PATH:-herdr}"
WS="$HERDR_ACTIVE_WORKSPACE_ID"
TAB="$HERDR_ACTIVE_TAB_ID"
DIR="${HERDR_ACTIVE_PANE_CWD:-$PWD}"

"$H" tab rename "$TAB" nvim >/dev/null

agent=$("$H" tab create --workspace "$WS" --cwd "$DIR" --label agent --no-focus)
"$H" pane run "$(printf '%s' "$agent" | jq -r '.result.root_pane.pane_id')" "$AGENT_CMD" >/dev/null

"$H" tab create --workspace "$WS" --cwd "$DIR" --label terminal --no-focus >/dev/null
"$H" tab create --workspace "$WS" --cwd "$DIR" --label server --no-focus >/dev/null
