#!/usr/bin/env zsh

COMMIT_MODI_SCRIPT="$HOME/.config/rofi/scripts/gitemoji/gitemoji-mode.sh"
CONF_PATH="$HOME/.config/rofi/scripts/gitemoji/gitemoji-mode.rasi"

rofi -modi "gitemoji:$COMMIT_MODI_SCRIPT" -show gitemoji -i -theme "$CONF_PATH"
