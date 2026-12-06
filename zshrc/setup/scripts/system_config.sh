#!/usr/bin/env zsh
# system_config.sh — the repo's files under /etc: udev rules, Adept's ldconfig entry, limits.d, zram, the packages.txt pacman hook
#
# Sourced by main.sh after the packages are in, or run on its own as your user (needs sudo).
# The video group and the limits apply from the next login. See lessons/misc.md.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi
repo="${SCRIPT_DIR:h:h:h}"

# ─── udev rules ───────────────────────────────────────────────────────────────
info "Installing udev rules..."
cmd "install udev rules; usermod -aG video"
# Copied, not linked: udev handles boot-time devices before /home is mounted.
# (52-digilent-usb.rules comes with digilent.adept.runtime.)
sudo install -Dm644 -t /etc/udev/rules.d \
  "$repo/udev/rules.d/69-probe-rs.rules" "$repo/udev/rules.d/80-fpga-ftdi.rules" \
  "$repo/udev/rules.d/99-esp32-usb-jtag.rules"
if [[ "$HOST" == thinkpad ]]; then
  sudo install -Dm644 -t /etc/udev/rules.d "$repo/udev/rules.d/99-thinkpad-leds.rules"
fi
# The backlight and ThinkPad LED rules grant write access to the video group.
sudo usermod -aG video "$USER"
sudo udevadm control --reload
sudo udevadm trigger

# ─── Digilent Adept ───────────────────────────────────────────────────────────
# Adept's .deb writes this in its postinst, which the AUR package skips; without it waveforms
# fails with "libdmgr.so.2: cannot open shared object file".
if pacman -Q digilent.adept.runtime &>/dev/null; then
  info "Registering Adept's library directory..."
  echo /usr/lib/digilent/adept | sudo tee /etc/ld.so.conf.d/digilent-adept-libraries.conf >/dev/null
  sudo ldconfig
fi

# ─── Limits ───────────────────────────────────────────────────────────────────
info "Linking limits.d..."
cmd "ln -sf security/limits.d/hyprland.conf /etc/security/limits.d/"
# Read by pam_limits at login, after /home is mounted, so a link is fine.
sudo mkdir -p /etc/security/limits.d
sudo ln -sf "$repo/security/limits.d/hyprland.conf" /etc/security/limits.d/

# ─── zram swap ────────────────────────────────────────────────────────────────
info "Installing the zram swap config..."
cmd "install systemd/zram-generator.conf /etc/systemd/"
# Copied, not linked: the generator runs at boot, before /home is mounted. Without the file it makes no swap.
sudo install -Dm644 "$repo/systemd/zram-generator.conf" /etc/systemd/zram-generator.conf
sudo systemctl daemon-reload
# start, not restart: restarting a full device moves all of it back into RAM, so a new size waits for
# the next boot
sudo systemctl start systemd-zram-setup@zram0

# ─── pacman hooks ─────────────────────────────────────────────────────────────
info "Installing the packages.txt pacman hook..."
cmd "install pacman/hooks/50-pacman-list.hook /etc/pacman.d/hooks/"
# Copied, not linked: pacman hooks must be root-owned.
sed -e "s|@USER@|$USER|" -e "s|@HOME@|$HOME|" "$repo/pacman/hooks/50-pacman-list.hook" |
  sudo install -Dm644 /dev/stdin /etc/pacman.d/hooks/50-pacman-list.hook

info "System config files installed (the video group and limits apply from the next login)."
