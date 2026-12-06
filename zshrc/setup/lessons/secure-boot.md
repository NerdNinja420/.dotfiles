# Secure Boot with shim and a Machine Owner Key

The ThinkPad (Lenovo 20X2) boots with Secure Boot on, because its locked BIOS cannot turn it off.
Set up 2026-10-14. The chain is firmware entry "Arch Linux" → `EFI/arch/shimx64.efi` →
`EFI/arch/grubx64.efi` (really systemd-boot) → `EFI/Linux/arch-linux.efi` (a UKI), all on the
ESP (`/boot/efi`). `scripts/secure_boot.sh` builds and maintains it; with Secure Boot off it does
nothing. For a new install see `reinstall.md`.

## Why
- The firmware only runs binaries signed by Microsoft. Microsoft signs shim (`shim-signed`,
  AUR); shim trusts its vendor's key plus every Machine Owner Key in its MokList. A MOK is
  enrolled in MokManager, shim's blue screen, not in the BIOS, so the BIOS lock does not matter.
- systemd-boot, not GRUB: shim refuses anything without a `.sbat` section, and systemd-boot
  ships one. shim always loads `grubx64.efi` from its own directory, so the signed copy is
  installed under that name.
- systemd-boot reads only FAT, so the kernel lives on the ESP, as a UKI: one file per kernel
  (about 44 MB) holding kernel, initramfs and command line, so all three are covered by one
  signature. mkinitcpio builds it (`default_uki` in `/etc/mkinitcpio.d/linux.preset`, command
  line from `/etc/kernel/cmdline`).
- Every shim reads the same MokList from NVRAM, so a key enrolled through one shim (Fedora's,
  the first time) works for any other.
- Every kernel, systemd or shim update replaces signed files with unsigned ones, so signing is
  done by hooks, installed by `secure_boot.sh`: `pacman/hooks/95-sbsign-bootloader.hook` runs
  `pacman/scripts/sbsign-bootloader` (shim, MokManager and signed systemd-boot into `EFI/arch`),
  and `initcpio/post/uki-sbsign` signs each UKI mkinitcpio builds.
- Fallback for when the firmware loses its entries: it runs `EFI/BOOT/BOOTX64.EFI` (a shim),
  whose `fbx64.efi` recreates an entry for every `EFI/*/BOOTX64.CSV`. `sbsign-bootloader` keeps
  both current and writes `EFI/arch/BOOTX64.CSV`.
- Enrolling the key needs the MokManager screen, the one step no script can do. `secure_boot.sh`
  queues the key (asking for a one-time password) and builds the whole chain before that first
  reboot, so MokManager is followed straight by Arch.
- `MOK.key` never leaves `/etc/secureboot` (root, mode 600). Anyone with it can sign code that
  this machine boots.

## Manual checklist
1. Run `scripts/main.sh` (or `scripts/secure_boot.sh` on its own). It asks for a one-time
   password for the key; `sudo mokutil --list-new | grep Subject` shows it queued (without sudo
   it prints nothing even when a key is queued).
2. Reboot. The Lenovo splash ("press any key to interrupt normal startup") is the firmware, not
   MokManager: do not press anything. On the blue screen: Enroll MOK → View key 0 (check the CN)
   → Continue → Yes → the password → Reboot.
3. `sudo mokutil --test-key /etc/secureboot/MOK.cer` should say "already enrolled".

## Recurring operations
- `bootctl status` shows which loader and entry booted (`Product: systemd-boot`,
  `Current Entry: arch-linux.efi`).
- "bad shim signature" or a "Security Violation": something in the chain is not signed by an
  enrolled key. Check `sudo sbverify --cert /etc/secureboot/MOK.crt` against
  `/boot/efi/EFI/arch/grubx64.efi` and `/boot/efi/EFI/Linux/arch-linux.efi`, and the
  `--test-key` from step 3. If the key was never enrolled, go through the checklist again.
- No blue screen after the password: check `ls /sys/firmware/efi/efivars | grep MokNew`. The
  request is consumed by the next boot, whether or not it was enrolled.
- `mkinitcpio` says "'…/EFI/Linux/arch-linux.efi' must be writable": the `EFI/Linux` directory
  is missing on the ESP.
- Repair a machine that no longer boots: see Recurring operations in `reinstall.md`.
