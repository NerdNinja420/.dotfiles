#!/usr/bin/env zsh
# cli_util.sh — shell and terminal tools
#
# Sourced by main.sh (step 2 of 9), or run on its own as your user (needs sudo and yay).
# TPM and the tmux plugins are installed later by post_install() in main.sh.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi

info "Installing CLI and TUI utilities..."

cmd "yay -S cli utilities"
yay -S --needed --noconfirm \
  fastfetch fzf jq eza fd vivid fish starship \
  ripgrep bat yazi btop tmux neovim

info "CLI utilities installed."
