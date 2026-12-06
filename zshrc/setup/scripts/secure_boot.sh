#!/usr/bin/env zsh
# secure_boot.sh — boot Arch with Secure Boot on: shim, systemd-boot and a UKI signed with our MOK
#
# Sourced by main.sh (step 9 of 9), or run on its own as your user (needs sudo and yay), e.g. from
# the arch-chroot of a reinstall, see lessons/reinstall.md. Does nothing with Secure Boot off and
# skips every step that is already done. Why it is built this way: lessons/secure-boot.md.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi
repo="${SCRIPT_DIR:h:h:h}"

info "Installing Secure Boot signing tools..."
cmd "yay -S sbsigntools mokutil shim-signed"
yay -S --needed --noconfirm sbsigntools mokutil shim-signed

if mokutil --sb-state 2>/dev/null | grep -q 'SecureBoot enabled'; then

  # ─── Machine Owner Key ────────────────────────────────────────────────────────
  if sudo test -f /etc/secureboot/MOK.key; then
    info "MOK already exists."
  else
    info "Creating the Machine Owner Key..."
    cmd "openssl req -x509 -> /etc/secureboot/MOK.{key,crt,cer}"
    sudo install -d -m700 /etc/secureboot
    # /etc/hostname, not $HOST: inside a reinstall's chroot $HOST is the live USB's name.
    sudo openssl req -newkey rsa:2048 -nodes -keyout /etc/secureboot/MOK.key -new -x509 -sha256 \
      -days 3650 -subj "/CN=$(</etc/hostname) Arch Secure Boot MOK/" -out /etc/secureboot/MOK.crt
    sudo openssl x509 -outform DER -in /etc/secureboot/MOK.crt -out /etc/secureboot/MOK.cer
    sudo chmod 600 /etc/secureboot/MOK.key
  fi

  # ─── Signing hooks ────────────────────────────────────────────────────────────
  # Copied, not linked: pacman hooks and what they run must be root-owned.
  info "Installing the Secure Boot signing hooks..."
  cmd "install sbsign-bootloader, 95-sbsign-bootloader.hook, initcpio/post/uki-sbsign"
  sudo install -Dm755 "$repo/pacman/scripts/sbsign-bootloader" /usr/local/bin/sbsign-bootloader
  sudo install -Dm644 "$repo/pacman/hooks/95-sbsign-bootloader.hook" \
    /etc/pacman.d/hooks/95-sbsign-bootloader.hook
  sudo install -Dm755 "$repo/initcpio/post/uki-sbsign" /etc/initcpio/post/uki-sbsign
  # Signed the bare kernel back when Fedora's GRUB booted it; the signed UKI replaced that.
  sudo rm -f /etc/pacman.d/hooks/95-sbsign-kernels.hook /usr/local/bin/sbsign-kernels

  # ─── Boot chain on the ESP ────────────────────────────────────────────────────
  info "Installing shim and signed systemd-boot to the ESP..."
  sudo /usr/local/bin/sbsign-bootloader
  esp=$(bootctl --print-esp-path)

  # The UKI holds kernel, initramfs and command line, so shim verifies all three.
  if [[ ! -s /etc/kernel/cmdline ]]; then
    info "Writing /etc/kernel/cmdline..."
    root_opts="root=UUID=$(findmnt -no UUID /) rw"
    [[ $(findmnt -no FSTYPE /) == btrfs ]] &&
      root_opts+=" rootflags=subvol=$(findmnt -no FSROOT / | sed 's|^/||')"
    echo "$root_opts quiet" | sudo tee /etc/kernel/cmdline >/dev/null
  fi
  if ! grep -q '^default_uki=' /etc/mkinitcpio.d/linux.preset; then
    info "Building a signed UKI..."
    cmd "default_uki in linux.preset; mkinitcpio -P"
    sudo install -d "$esp/EFI/Linux"   # mkinitcpio refuses ("must be writable") without it
    sudo sed -i "s|^#default_uki=.*|default_uki=\"$esp/EFI/Linux/arch-linux.efi\"|" /etc/mkinitcpio.d/linux.preset
    grep -q '^default_uki=' /etc/mkinitcpio.d/linux.preset ||
      echo "default_uki=\"$esp/EFI/Linux/arch-linux.efi\"" | sudo tee -a /etc/mkinitcpio.d/linux.preset >/dev/null
    sudo mkinitcpio -P
  fi
  if sudo test ! -f "$esp/loader/loader.conf"; then
    printf 'default arch-linux.efi\ntimeout 3\neditor no\n' | sudo install -Dm644 /dev/stdin "$esp/loader/loader.conf"
  fi
  if ! efibootmgr | grep -q '\\EFI\\arch\\shimx64.efi'; then
    info "Adding the \"Arch Linux\" firmware boot entry..."
    esp_dev=$(findmnt -no SOURCE "$esp")
    sudo efibootmgr --create --disk "/dev/$(lsblk -no PKNAME "$esp_dev")" \
      --part "$(<"/sys/class/block/${esp_dev:t}/partition")" \
      --label "Arch Linux" --loader '\EFI\arch\shimx64.efi'
  fi

  # ─── Enrollment ───────────────────────────────────────────────────────────────
  # shim only boots what an enrolled key signed. Enrolling takes the blue MokManager screen at
  # the next boot, the one step no script can do; queueing the key for it is done here.
  if sudo mokutil --test-key /etc/secureboot/MOK.cer 2>/dev/null | grep -q 'already enrolled'; then
    info "MOK is enrolled."
  else
    if [[ -z $(sudo mokutil --list-new 2>/dev/null) ]]; then
      info "Queueing the MOK for enrollment..."
      sudo mokutil --timeout -1   # otherwise MokManager gives up after about 10 seconds
      input "Choose a one-time password; MokManager asks for it once at the next boot:"
      sudo mokutil --import /etc/secureboot/MOK.cer || warn "mokutil --import failed; re-run to retry."
    fi
    warn "Reboot and enroll the key in MokManager: see lessons/secure-boot.md (Manual checklist)."
  fi
else
  info "Secure Boot is off; skipping signing."
fi
