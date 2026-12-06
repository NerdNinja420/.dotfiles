#!/bin/bash
# launch-kitmux.sh: open kitty on a tmux session.

case ${1:-} in
-h | --help)
    cat <<'EOF'
Usage: launch-kitmux.sh [dir]

Opens a kitty window running tmux. Without an argument it attaches to default-session when no client is
attached to it, creates default-session when it does not exist (tmux-continuum then restores the saved
sessions), and otherwise attaches to the lowest default-session-N with no client, or creates one with the
first unused N. Bound to SUPER+A.

Examples:
  open a terminal                   `launch-kitmux.sh`
  open a terminal in a directory    `launch-kitmux.sh ~/school/notes`

Options:
  -h, --help                show this help
  dir                       always start a new session in dir, named default-session or the first free
                            default-session-N; kitty's open-here.sh passes the active tmux pane's directory
EOF
    exit 0
    ;;
esac

SESSION_BASE="default-session"

# The session to open, as "attach NAME" or "new NAME": base when it has no client, base when it does not
# exist (continuum then restores the saved sessions), the lowest base-N with no client, else a new base-N
# with the first unused N. Names match exactly; a session with one client or more counts as attached.
pick_session() {
    local base=$1 sessions clients free n
    sessions=$(tmux list-sessions -F '#{session_name} #{session_attached}' 2>/dev/null)
    clients=$(awk -v s="$base" '$1 == s { print $2 }' <<<"$sessions")
    if [ -z "$clients" ]; then
        echo "new $base"
        return
    fi
    if [ "$clients" = 0 ]; then
        echo "attach $base"
        return
    fi
    free=$(awk -v p="$base-" '
        index($1, p) == 1 && $2 == 0 {
            n = substr($1, length(p) + 1)
            if (n ~ /^[0-9]+$/) print n
        }
    ' <<<"$sessions" | sort -n | head -1)
    if [ -n "$free" ]; then
        echo "attach $base-$free"
        return
    fi
    n=1
    while awk -v s="$base-$n" '$1 == s { found = 1 } END { exit !found }' <<<"$sessions"; do
        n=$((n + 1))
    done
    echo "new $base-$n"
}

# Optional directory argument: always start a fresh session there, since
# attaching to an existing one would ignore it. "=" makes the name match exact.
if [ -n "$1" ]; then
    name=$SESSION_BASE
    i=1
    while tmux has-session -t "=$name" 2>/dev/null; do
        name="${SESSION_BASE}-$i"
        i=$((i + 1))
    done
    exec kitty tmux new-session -s "$name" -c "$1"
fi

read -r action name <<<"$(pick_session "$SESSION_BASE")"
if [ "$action" = attach ]; then
    kitty tmux attach-session -t "=$name"
else
    kitty tmux new-session -s "$name"
fi
