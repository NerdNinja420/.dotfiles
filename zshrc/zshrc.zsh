# Function to run neofetch if not insight tmux or neovim
if ! ([ -n "$TMUX" ] || [ -n "$NVIM" ] || [ "$TTY" = "/dev/tty1" ] || [ "$TERM" = "linux" ] || [ "$TERM_PROGRAM" = "vscode" ]); then
  fastfetch
fi

source ~/.config/zshrc/modules/path.zsh
source ~/.config/zshrc/modules/plugins.zsh
source ~/.config/zshrc/modules/completion.zsh
source ~/.config/zshrc/modules/historyy.zsh
source ~/.config/zshrc/modules/extra.zsh
source ~/.config/zshrc/modules/aliases.zsh

source ~/.config/zshrc/plugins/fzf.sh

# launch Hyprland on Startup
if [ "$TTY" = "/dev/tty1" ]; then
  ~/.config/rofi/scripts/theme/thememode.sh --init
  start-hyprland
fi

# Follow the client's Catppuccin flavor over ssh.
# $CATPPUCCIN_FLAVOR arrives via SendEnv/AcceptEnv (zshrc/setup/lessons/remote-ssh.md
# section 6). nvim and oh-my-posh read it directly, but the file-driven TUIs —
# lazygit, btop, yazi, zathura, tmux — only follow the current_theme symlinks, so
# flip those too. --remote is the TUI-only path: it never touches the waybar or
# Zen restarts, which would pkill a running process here and then fail to bring
# it back with no Wayland display to reconnect to.
# Also gated on SSH_CONNECTION so a stray local export cannot silently re-theme
# the whole desktop. Guarded on a real difference, so after the first login this
# costs one cat. Runs before the omp init below, which reads the symlink it
# re-points.
if [[ -n "$SSH_CONNECTION" && -n "$CATPPUCCIN_FLAVOR" ]] &&
   [[ "$CATPPUCCIN_FLAVOR" != "$(cat ~/.local/share/nvim/catppuccin-flavor 2>/dev/null)" ]]; then
  ~/.config/rofi/scripts/theme/thememode.sh --remote "$CATPPUCCIN_FLAVOR"
fi

# ohmyposh setup
# Locally this must stay the current_theme symlink: omp bakes the config path in
# at init, so a flavor switch is picked up only because the symlink moves under
# it (see TRAPWINCH below). Over SSH there is no local symlink worth following,
# so an inherited $CATPPUCCIN_FLAVOR names the flavor file directly.
if [[ -n "$CATPPUCCIN_FLAVOR" ]]; then
  _omp_theme="$HOME/.config/ohmyposh/themes/catppuccin-${CATPPUCCIN_FLAVOR}.toml"
else
  _omp_theme="$HOME/.config/ohmyposh/themes/current_theme.toml"
fi
eval "$(oh-my-posh init zsh --config $_omp_theme)"
unset _omp_theme

# Repaint the already-drawn prompt when the Catppuccin flavor changes.
# oh-my-posh bakes PS1 into a static string inside its precmd hook (it even
# `unsetopt PROMPT_SUBST`), so `zle reset-prompt` alone would just re-expand the
# same frozen string. Re-render first, then redraw. thememode.sh signals every
# running zsh after swapping the theme symlink; WINCH is used rather than USR1
# because its default action is "ignore", so a zsh that never loaded this trap
# (a non-interactive `zsh script.zsh`) is unharmed instead of killed.
# Genuine terminal resizes land here too, which is a bonus: the prompt's
# right-aligned filler is computed from --terminal-width and now recomputes.
# `zle .reset-prompt`, with the dot, is load-bearing: zsh-vi-mode wraps the
# `reset-prompt` widget and the undotted call is silently swallowed (PS1 updates,
# nothing repaints). The dot calls the builtin widget directly — the same thing
# oh-my-posh does in its own _omp_zle-line-init.
# _omp_status is set by omp's precmd, so it is empty until the first prompt; a
# terminal that resizes while zsh starts (VSCodium's does) would otherwise hand
# omp `--status=` and print its usage instead of a prompt.
TRAPWINCH() {
  (( $+functions[_omp_get_prompt] )) && [[ -n $_omp_status ]] || return 0
  eval "$(_omp_get_prompt primary --eval)"
  zle && zle .reset-prompt
}

# Re-source safety for zsh-vi-mode.
# zsh-vi-mode installs its cursor / "start each prompt in insert mode" logic
# once, as a zle-line-init widget (guarded by ZVM_INIT_DONE, and zinit guards
# reloading the plugin). Re-running `source ~/.zshrc` reloads fzf and oh-my-posh
# below/above — both of which re-wrap zle-line-init — but NOT zsh-vi-mode, so
# zvm falls out of the widget chain and new prompts stop switching to the insert
# cursor until an explicit mode change (ESC then a). Only on a genuine re-source
# (ZVM_INIT_DONE already true) re-assert zvm so it sits back on top; a fresh
# shell is left to zvm's own deferred init.
if [[ -o interactive ]] && (( $+functions[zvm_init] )) && [[ $ZVM_INIT_DONE == true ]]; then
  ZVM_INIT_DONE=false
  zvm_init
fi
