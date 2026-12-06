#!/usr/bin/env zsh
# base_system.sh — Hyprland, its companion tools and the Wayland desktop stack
#
# Sourced by main.sh (step 1 of 9), or run on its own as your user (needs sudo and yay).

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi

info "Installing Hyprland and Wayland compositor stack..."

# waybar-git: 0.15.0 still sends "dispatch workspace N", which Hyprland's Lua IPC rejects, so
# clicking a workspace does nothing. The Lua dispatch fix is only on master; back to waybar at 0.16.
cmd "yay -S base system"
yay -S --needed --noconfirm \
  hyprland hyprlock hypridle xdg-desktop-portal-hyprland hyprpicker \
  swww waybar-git waybar-updates rofi-wayland swaync wl-clipboard cliphist \
  swayosd-git brightnessctl udiskie devify polkit-gnome playerctl \
  pyprland grim slurp

info "Base system packages installed."
