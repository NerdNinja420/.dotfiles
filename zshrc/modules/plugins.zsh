# install zinit if no already installed and loads Zsh plugins via Zinit.

ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
if [ ! -d "$ZINIT_HOME" ]; then
   mkdir -p "$(dirname $ZINIT_HOME)"
   git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "${ZINIT_HOME}/zinit.zsh"

# vi mode if not insight nvim
# if ! ([ -n "$NVIM" ]); then
  zinit ice depth=1
  zinit light Aloxaf/fzf-tab                  # Tab to reveal a popup-windows showing fuzzy-completion 
  [[ -n "$SSH_TTY" ]] && ZVM_CURSOR_STYLE_ENABLED=false
  zinit light jeffreytse/zsh-vi-mode          # Edit command like in vim mode
  zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
  zstyle ':fzf-tab:*' fzf-command ftb-tmux-popup
  zstyle ':fzf-tab:complete:cd:*' popup-pad 30 0
  zstyle ':fzf-tab:*' popup-min-size 50 8
  ZVM_LINE_INIT_MODE=$ZVM_MODE_INSERT
# fi

zvm_vi_yank () {
  zvm_yank
  printf %s "${CUTBUFFER}" |  wl-copy -n
  zvm_exit_visual_mode
}

# plugins 
zinit light zsh-users/zsh-completions           # Adds "extra completions" for commands like git,...
zinit light zsh-users/zsh-autosuggestions       # Auto suggests (the grey texts)
zinit light zsh-users/zsh-syntax-highlighting   # Highlighs commands 

