#!/bin/bash
# launch-kitmux-ssh.sh: open kitty on a tmux session on rhome, over ssh.

case ${1:-} in
-h | --help)
    cat <<'EOF'
Usage: launch-kitmux-ssh.sh [kitmux-tag=ID]

Opens a kitty window with a tmux session on the host rhome. Run locally ($SSH_CONNECTION unset), it starts
kitty running ssh to rhome, which runs this same script there under zsh -l. Run over ssh, it attaches to
ssh-session when no client is attached to it, creates ssh-session when it does not exist (tmux-continuum then
restores the saved sessions), and otherwise attaches to the lowest ssh-session-N with no client, or creates
one with the first unused N.
Bound to SUPER+S on the thinkpad.

Examples:
  open a kitmux window on rhome     `launch-kitmux-ssh.sh`

Options:
  -h, --help                show this help
  kitmux-tag=ID             added by the local side to the remote command line and otherwise ignored: it
                            marks the remote process tree so close-window can find and kill the session

Environment:
  SSH_CONNECTION            set by sshd; decides whether this is the local or the remote side
  CATPPUCCIN_FLAVOR         set from ~/.local/share/nvim/catppuccin-flavor and forwarded with ssh's SendEnv,
                            so the remote TUIs use the local flavor
EOF
    exit 0
    ;;
esac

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

if [ -z "$SSH_CONNECTION" ]; then
    # The tag rides along on the ssh command line, where close-window can read
    # it back off this window's process tree. Passed on to the remote copy of
    # this script it becomes, over there, the marker on the process the tmux
    # client descends from — the only thread tying the window on this machine
    # to the session on that one. The script itself ignores the argument.
    tag="kitmux-tag=$(cat /proc/sys/kernel/random/uuid 2>/dev/null || echo "$$-$RANDOM")"
    # Nothing on this path is an interactive zsh — Hyprland execs this script,
    # kitty execs the ssh binary — so the flavor has to be set right here or
    # SendEnv has nothing to forward and the remote TUIs come up in the remote
    # box's flavor. Read fresh per launch; kitty hands its env down to ssh.
    CATPPUCCIN_FLAVOR="$(cat ~/.local/share/nvim/catppuccin-flavor 2>/dev/null)" \
        kitty ssh -t rhome "zsh -l /home/nerdninja420/.config/hypr/scripts/launch-kitmux-ssh.sh $tag"

else
    # Its own family, kept clear of the default-session-N that kitmux run
    # locally on that machine hands out: sharing the pool meant an ssh window
    # could land in the session sitting in front of whoever is at that machine.
    SESSION_BASE="ssh-session"

    read -r action name <<<"$(pick_session "$SESSION_BASE")"
    if [ "$action" = attach ]; then
        tmux attach-session -t "=$name"
    else
        tmux new-session -s "$name"
    fi
fi
