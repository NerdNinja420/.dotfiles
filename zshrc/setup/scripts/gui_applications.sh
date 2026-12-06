#!/usr/bin/env zsh
# gui_applications.sh — desktop applications
#
# Sourced by main.sh (step 4 of 9), or run on its own as your user (needs sudo and yay).

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi

info "Installing GUI applications..."

cmd "yay -S gui applications"
yay -S --needed --noconfirm \
  pavucontrol satty nemo zathura zathura-pdf-mupdf qimgv-light mpv

info "GUI applications installed."
