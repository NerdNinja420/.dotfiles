#!/usr/bin/env zsh
# network.sh — Bluetooth, Wi-Fi through iwd and sshd's AcceptEnv
#
# Sourced by main.sh (step 5 of 9), or run on its own as your user (needs sudo and yay).
# Services are enabled later by enable_services() in main.sh.
# See lessons/iwd.md and lessons/remote-ssh.md.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi

# ─── Bluetooth Setup ──────────────────────────────────────────────────────────
info "Installing Bluetooth packages..."
cmd "yay -S bluetooth"
yay -S --needed --noconfirm bluez bluetui

# ─── Wi-Fi Setup ──────────────────────────────────────────────────────────────
info "Installing Wi-Fi management tools..."
cmd "yay -S wifi tools"
yay -S --needed --noconfirm iwd impala

# NetworkManager with iwd as the Wi-Fi backend; the reasons are in the files and lessons/iwd.md.
# Copied, not linked: iwd, NetworkManager and systemd read these before /home is mounted.
CONFIG_DIR="${SCRIPT_DIR:h:h:h}"
sudo install -Dm644 "$CONFIG_DIR/iwd/main.conf" /etc/iwd/main.conf
# The DriverQuirks only adopt an interface that exists when iwd starts, so iwd waits for wlan0 (the
# name iwd's 80-iwd.link keeps).
sudo install -Dm644 "$CONFIG_DIR/systemd/system/iwd.service.d/wait-for-wlan.conf" \
  /etc/systemd/system/iwd.service.d/wait-for-wlan.conf
sudo systemctl daemon-reload
sudo install -Dm644 "$CONFIG_DIR/NetworkManager/conf.d/wifi-backend.conf" \
  /etc/NetworkManager/conf.d/wifi-backend.conf

# ─── sshd: let the client's Catppuccin flavor through ─────────────────────────
# Remote TUIs read this box's own flavor file, so ssh'ing in from a latte
# machine used to paint mocha into a latte terminal. The client sends
# $CATPPUCCIN_FLAVOR (SendEnv, see ssh/config); sshd drops any client
# environment not explicitly allowed, so it has to be accepted here.
# See zshrc/setup/lessons/remote-ssh.md section 6.
if [[ -f /etc/ssh/sshd_config ]]; then
  if grep -qE '^[[:space:]]*AcceptEnv.*\bCATPPUCCIN_FLAVOR\b' /etc/ssh/sshd_config; then
    info "sshd already accepts CATPPUCCIN_FLAVOR."
  else
    info "Allowing CATPPUCCIN_FLAVOR through sshd..."
    cmd "tee -a /etc/ssh/sshd_config <<< 'AcceptEnv CATPPUCCIN_FLAVOR'"
    echo 'AcceptEnv CATPPUCCIN_FLAVOR' | sudo tee -a /etc/ssh/sshd_config >/dev/null
    sudo systemctl reload sshd 2>/dev/null || true
  fi
else
  warn "/etc/ssh/sshd_config not found; skipping CATPPUCCIN_FLAVOR AcceptEnv."
fi

info "Network packages installed."
