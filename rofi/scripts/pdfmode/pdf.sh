#!/usr/bin/env zsh

PDFMODE_SCRIPT="$HOME/.config/rofi/scripts/pdfmode/pdfmode.sh"
CONF_PATH="$HOME/.config/rofi/scripts/pdfmode/pdfmode.rasi"
NOTES_DIR="${1:-$HOME/school/notes}"

# Show PDF list using the custom modi
rofi -modi "pdfmode:$PDFMODE_SCRIPT $NOTES_DIR" -show pdfmode -i -theme "$CONF_PATH"

# if [[ -z $file ]]; then
#     warn "No file selected. Exiting."
#     exit 1
# fi
#
# info "Opening PDF: $file"
# cmd "Zathura: zathura "$file" > /dev/null 2>&1"
# zathura "$file" >/dev/null 2>&1 &
