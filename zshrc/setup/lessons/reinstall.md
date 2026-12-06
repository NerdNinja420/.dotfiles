# Reinstalling Arch on the ThinkPad

How to put Arch on the ThinkPad (Lenovo L14 Gen 2) from nothing: a new SSD, a wiped disk, or an
install too broken to repair. Secure Boot cannot be turned off here, which changes how the base
system goes in; from the first boot on, `scripts/main.sh` does the rest. The first install
(2026-10-14) was done this way from an installed Fedora; these steps do it from a live USB.

## Why
- The firmware only starts code signed by Microsoft, and the BIOS is locked. The official Arch
  ISO is not signed, so it does not boot here. Fedora and Ubuntu live images are (through shim),
  so Arch is installed from one of those with the bootstrap tarball and `pacstrap`.
- The installed system cannot boot until its boot chain is signed with a key shim trusts, and
  enrolling that key takes a reboot through MokManager. So the chain is built and the key queued
  from inside the chroot, before the first boot: `scripts/secure_boot.sh` runs on its own for
  that. The first boot then shows MokManager and continues straight into Arch.
- `~/.ssh` is a secret and not in any repo; `main.sh` needs it to clone the private repos
  (elipmoc.nvim, lock-media). Anything else not pushed to a git remote is gone with the disk.

## Manual checklist

### Before
1. Back up `~/.ssh`, and anything not pushed to a git remote.
2. Write a Fedora Workstation (or Ubuntu) live image to a USB stick; find the stick with `lsblk`:
   `sudo dd if=<image>.iso of=/dev/sdX bs=4M status=progress oflag=sync`

### Base system, from the live USB
3. Boot the stick: press F12 at the Lenovo splash for the boot menu. Open a terminal, `sudo -i`.
4. Subvolumes and mounts. The layout is `nvme0n1p1` ESP (FAT32), `nvme0n1p2` ext4 `/boot` and
   `nvme0n1p3` btrfs holding `@arch` and `@arch-home`. Keep `@arch-home` to keep your home;
   delete and recreate `@arch` (on a new disk, partition first and create both):
   ```sh
   mount /dev/nvme0n1p3 /mnt
   btrfs subvolume delete /mnt/@arch/var/lib/portables /mnt/@arch/var/lib/machines /mnt/@arch
   btrfs subvolume create /mnt/@arch
   umount /mnt
   mount -o subvol=@arch,compress=zstd:1 /dev/nvme0n1p3 /mnt
   mkdir -p /mnt/home /mnt/boot
   mount -o subvol=@arch-home,compress=zstd:1 /dev/nvme0n1p3 /mnt/home
   mount /dev/nvme0n1p2 /mnt/boot && mkdir -p /mnt/boot/efi && mount /dev/nvme0n1p1 /mnt/boot/efi
   ```
5. Arch's tools, in a chroot of the bootstrap tarball, with the target bound in:
   ```sh
   cd /tmp && curl -LO https://geo.mirror.pkgbuild.com/iso/latest/archlinux-bootstrap-x86_64.tar.zst
   tar xf archlinux-bootstrap-x86_64.tar.zst --numeric-owner
   sed -i 's|^#Server = https://geo|Server = https://geo|' root.x86_64/etc/pacman.d/mirrorlist
   mount --bind root.x86_64 root.x86_64 && mount --rbind /mnt root.x86_64/mnt
   root.x86_64/bin/arch-chroot root.x86_64
   pacman-key --init && pacman-key --populate archlinux
   pacstrap -K /mnt base base-devel linux linux-firmware intel-ucode sof-firmware btrfs-progs \
     networkmanager iwd sudo zsh git neovim openssh sbsigntools efibootmgr mokutil zram-generator man-db
   genfstab -U /mnt >> /mnt/etc/fstab
   arch-chroot /mnt
   ```
6. In the new system (still nested in the bootstrap chroot):
   ```sh
   echo thinkpad > /etc/hostname      # the configs key ThinkPad-only settings on this name
   sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen
   echo LANG=en_US.UTF-8 > /etc/locale.conf
   useradd -m -G wheel -s /bin/zsh nerdninja420 && passwd nerdninja420
   echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/wheel
   systemctl enable NetworkManager
   su - nerdninja420
   ```
7. As your user: restore `~/.ssh` from the backup (`chmod 700 ~/.ssh`, `chmod 600` on the keys),
   then clone the dotfiles, build yay, and build the signed boot chain. `secure_boot.sh` creates
   the key, signs everything, adds the "Arch Linux" firmware entry and asks for a one-time
   password for MokManager:
   ```sh
   git clone -b usb64 git@github.com:NerdNinja420/dotfiles.git ~/.config
   git clone https://aur.archlinux.org/yay-bin.git /tmp/yay-bin && (cd /tmp/yay-bin && makepkg -si)
   ~/.config/zshrc/setup/scripts/secure_boot.sh
   ```
8. Leave both chroots (`exit` three times), `umount -R /mnt`, reboot and pull the stick out.

### First boot
9. MokManager appears: enroll the key as in step 2 of the checklist in `secure-boot.md`.
10. Arch boots to a TTY. Log in, connect Wi-Fi with `nmtui`, run
    `~/.config/zshrc/setup/scripts/main.sh`, then reboot. Its `secure_boot.sh` step finds
    everything done and changes nothing.

## Recurring operations
- Repair instead of reinstall: steps 3 to 5 without deleting or creating anything (mount the
  existing `@arch`, skip `pacstrap` and `genfstab`), then `arch-chroot /mnt`.
- Keep a Fedora or Ubuntu live USB around: with Secure Boot locked on, it is the only way back
  into a machine that no longer boots.
