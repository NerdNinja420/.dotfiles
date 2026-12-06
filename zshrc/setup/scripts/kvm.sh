#!/usr/bin/env zsh
# kvm.sh — KVM/libvirt for VMs and the Android emulator: libvirtd, groups, the NAT network
#
# Sourced by main.sh after the packages are in, or run on its own as your user (needs sudo).
# Skips everything when libvirt is not installed. See lessons/kvm.md.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
  svc() { "$@" || warn "'$*' failed; continuing."; }
fi

setup_kvm() {
  if ! pacman -Q libvirt &>/dev/null; then
    warn "libvirt is not installed; skipping KVM setup."
    return
  fi
  grep -qE 'vmx|svm' /proc/cpuinfo ||
    warn "CPU reports no VT-x/AMD-V: enable virtualization in the firmware setup."

  info "Setting up KVM/libvirt..."
  cmd "systemctl enable --now libvirtd; usermod -aG libvirt,kvm; virsh net-autostart default"
  svc sudo systemctl enable --now libvirtd.service
  # libvirt: its polkit rule gives qemu:///system without a password prompt.
  # kvm: the Android emulator opens /dev/kvm directly. systemd's udev rule makes it 0666,
  # but Android's setup docs rely on the group, and so does any stricter rule.
  sudo usermod -aG libvirt,kvm "$USER"
  # The NAT network ships defined but stopped; guests on it get no network until it runs.
  svc sudo virsh net-autostart default
  sudo virsh net-list --name | grep -qx default || svc sudo virsh net-start default

  info "KVM/libvirt ready (groups apply from the next login)."
  warn "Android emulator: install the SDK and an AVD by hand, see lessons/kvm.md (Manual checklist)."
}

setup_kvm
