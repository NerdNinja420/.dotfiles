#!/usr/bin/env zsh
# extra.sh — laptop extras: swipe gestures, kernel modules kept across upgrades
#
# Sourced by main.sh (step 8 of 9), or run on its own as your user (needs sudo and yay).

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi

# ─── Laptop: Swipe Gestures ───────────────────────────────────────────────────
info "Installing libinput-gestures for swipe gesture support..."

cmd "yay -S libinput-gestures"
yay -S --needed --noconfirm libinput-gestures

info "libinput-gestures installed."
info "Add 'libinput-gestures &' to your Hyprland exec-once config to activate."

# ─── Kernel modules across upgrades ───────────────────────────────────────────
# A kernel upgrade deletes the running kernel's modules, so anything loaded before
# the next reboot (tun for the VPN, USB storage) fails. This keeps them until then.
info "Installing kernel-modules-hook..."
cmd "yay -S kernel-modules-hook"
yay -S --needed --noconfirm kernel-modules-hook
