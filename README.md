# .dotfiles

My Arch Linux setup: Hyprland configured in Lua, Catppuccin everywhere.

![Desktop](screenshots/desktop.png)

## Stack

| | |
|---|---|
| Compositor | Hyprland, hypridle, hyprlock |
| Bar, launcher, notifications | waybar, rofi, swaync |
| Terminal and shell | kitty, tmux, zsh |
| Editor | Neovim |
| Files and media | yazi, mpv, zathura |
| Theming | Catppuccin for GTK, Qt (Kvantum) and every app above |

## Worth a look

- [`hypr/`](hypr): the Hyprland config, split into Lua modules, and the desktop's scripts
- [`zshrc/setup/`](zshrc/setup): scripts that install a fresh Arch machine, and lessons on what they can't do (Secure Boot, iwd, remote SSH, …)
- [`pacman/hooks/`](pacman/hooks): re-signs the bootloader for Secure Boot whenever it is updated
- [`udev/rules.d/`](udev/rules.d): device access for ESP32, FPGA and probe-rs debugging

## Credits

- [`nvim/`](nvim) started from [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim).
- The rest started as a clone of [Matt-FTW/dotfiles](https://github.com/Matt-FTW/dotfiles).
