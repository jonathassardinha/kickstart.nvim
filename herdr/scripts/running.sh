#!/bin/sh
# List panes, across all workspaces, whose shell is running a foreground
# command (e.g. `npm run dev`). Pick a number to jump to it.
export PATH="$HOME/.homebrew/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
H="${HERDR_BIN_PATH:-herdr}"
IGNORE=" ${HERDR_RUNNING_IGNORE:-nvim vim} "   # process names to hide
LIST=$(mktemp); trap 'rm -f "$LIST"' EXIT

ws_json=$("$H" workspace list)
for ws in $(printf '%s' "$ws_json" | jq -r '.result.workspaces[].workspace_id'); do
  ws_label=$(printf '%s' "$ws_json" | jq -r --arg w "$ws" '.result.workspaces[] | select(.workspace_id==$w) | .label')
  tabs_json=$("$H" tab list --workspace "$ws")
  "$H" pane list --workspace "$ws" | jq -r '.result.panes[] | select(.agent == null) | "\(.pane_id) \(.tab_id)"' |
  while read -r pane tab; do
    info=$("$H" pane process-info --pane "$pane" 2>/dev/null) || continue
    line=$(printf '%s' "$info" | jq -r '
      .result.process_info as $p
      | select($p.foreground_process_group_id != null and $p.foreground_process_group_id != $p.shell_pid)
      | ([$p.foreground_processes[]? | select(.pid == $p.foreground_process_group_id)] + ($p.foreground_processes // []))[0]
      | select(. != null)
      | . as $proc
      | ($proc.cmdline // "") as $c
      | (($proc.argv // []) | join(" ")) as $a
      | "\($proc.name)\t\(if $c != "" then $c elif $a != "" then $a else $proc.name end)"')
    [ -n "$line" ] || continue
    name=${line%%"	"*}; cmd=${line#*"	"}
    case "$IGNORE" in *" $name "*) continue ;; esac
    tab_label=$(printf '%s' "$tabs_json" | jq -r --arg t "$tab" '.result.tabs[] | select(.tab_id==$t) | .label')
    printf '%s\t%s\t%s\t%s\t%s\n' "$ws" "$tab" "$ws_label" "$tab_label" "$cmd" >> "$LIST"
  done
done

if [ ! -s "$LIST" ]; then
  echo "Nothing running."; printf "\n[enter to close] "; read -r _; exit 0
fi

echo "Running commands:"; echo
awk -F'\t' '{ printf "  %d) %-20s › %-10s  %s\n", NR, $3, $4, substr($5,1,70) }' "$LIST"
printf "\nJump to # (enter to close): "; read -r n
case "$n" in ''|*[!0-9]*) exit 0 ;; esac
row=$(sed -n "${n}p" "$LIST"); [ -n "$row" ] || exit 0
ws=$(printf '%s' "$row" | cut -f1); tab=$(printf '%s' "$row" | cut -f2)
"$H" workspace focus "$ws" >/dev/null && "$H" tab focus "$tab" >/dev/null
