# Miscellaneous

Small items without a lesson of their own.

## Why
- Machine-specific config is keyed on hostname, not distro (both machines run Arch): `thinkpad`
  is the L14 with the 1366x768 panel and no media keys; anything else gets the defaults. The
  checks live in `hypr/lua/config/{machine,monitors}.lua`, `rofi/scripts/theme/thememode.sh`
  (`kitty/machine.conf`), `tmux/conf/plugins.conf` and the udev rules in `scripts/system_config.sh`. A new
  machine needs a unique hostname.
- Backlight and ThinkPad LED permissions come from udev rules that grant the `video` group;
  `scripts/system_config.sh` installs them and adds you to `video`, which applies from the next login.

## Recurring operations
- Keep `scripts/packages.txt` up to date after installing or removing packages:
  `pacman -Qe > ~/.config/zshrc/setup/scripts/packages.txt`
- Zen live theme switching: re-run `browser/zen/install` after reinstalling
  zen-browser-bin, see `theme-live-reload.md`.
