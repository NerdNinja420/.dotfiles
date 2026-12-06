#!/bin/sh
# Usage: open-here.sh <yazi|term>
# Opens yazi or a new kitmux terminal in the current directory. Run from kitty's
# `launch --cwd=current`, but inside tmux that cwd is where the tmux client
# started, so use the active pane of the tmux client this kitty is running.

dir=$PWD
kitty_pid=${KITTY_PID:-$PPID}

pane=$(tmux list-clients -F '#{client_pid} #{pane_current_path}' 2>/dev/null |
  while read -r pid path; do
    if [ "$(ps -o ppid= -p "$pid" | tr -d ' ')" = "$kitty_pid" ]; then
      printf '%s\n' "$path"
      break
    fi
  done)
[ -n "$pane" ] && dir=$pane

# Through hyprland, so the new window outlives this kitty
case $1 in
  yazi) cmd="kitty --class yazi-here yazi \"$dir\"" ;;
  term) cmd="$HOME/.config/hypr/scripts/launch-kitmux.sh \"$dir\"" ;;
  *) echo "usage: $0 <yazi|term>" >&2; exit 1 ;;
esac
hyprctl dispatch "hl.dsp.exec_cmd([==[$cmd]==])"
