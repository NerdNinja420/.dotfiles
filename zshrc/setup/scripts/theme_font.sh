#!/usr/bin/env zsh
# theme_font.sh — Catppuccin GTK/Qt themes, cursors and fonts
#
# Sourced by main.sh (step 7 of 9), or run on its own as your user (needs sudo and yay).
# The icon theme and the font cache rebuild are in post_install() in main.sh.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi

# ─── Install GTK/QT Theme ─────────────────────────────────────────────────────
info "Installing Catppuccin GTK/QT themes..."

cmd "yay -S theme packages"
yay -S --needed --noconfirm \
  catppuccin-gtk-theme-{latte,frappe,macchiato,mocha} \
  catppuccin-cursors-{latte,frappe,macchiato,mocha} \
  qt5ct qt5-wayland qt6-wayland kvantum kvantum-qt5 nwg-look

# ─── Install Fonts ────────────────────────────────────────────────────────────
info "Installing fonts..."

cmd "yay -S fonts"
yay -S --needed --noconfirm \
  ttf-jetbrains-mono-nerd \
  ttf-nerd-fonts-symbols ttf-nerd-fonts-symbols-mono \
  ttf-nerd-fonts-symbols-common \
  woff2-font-awesome noto-fonts-cjk

info "Themes and fonts installed."
