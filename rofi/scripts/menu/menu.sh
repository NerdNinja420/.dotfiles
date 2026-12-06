#!/usr/bin/env bash
# Picker of pickers. Bind this to one key; see menu-mode.sh for the mode itself.
#
# menu-mode.sh writes the chosen command here instead of running it, so the picker is
# only launched once this rofi has exited and the two never overlap.

MENU="$HOME/.config/rofi/scripts/menu/menu-mode.sh"
CONF="$HOME/.config/rofi/scripts/menu/menu.rasi"

choice_file="$(mktemp)"
trap 'rm -f "$choice_file"' EXIT

MENU_CHOICE_FILE="$choice_file" \
  rofi -modi "menu:$MENU" -show menu -i -theme "$CONF"

cmd="$(cat "$choice_file" 2>/dev/null)"
[[ -n $cmd ]] || exit 0

rm -f "$choice_file"; trap - EXIT
exec $cmd
