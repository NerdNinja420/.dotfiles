# configures Zsh's tab completion behavior and styles
 
autoload -U compinit && compinit 

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no

# Load after compinit
autoload -U history-beginning-search-backward history-beginning-search-forward

# zsh-vi-mode
# Ensure the the keymaps are set
zle-line-init() {
    bindkey "^p" history-beginning-search-backward
    bindkey "^n" history-beginning-search-forward
}
zle -N zle-line-init

# Bind in insert mode
# bindkey -M viins '^p' history-beginning-search-backward
# bindkey -M viins '^n' history-beginning-search-forward
#
# # Bind in command mode (normal mode)
# bindkey -M vicmd '^p' history-beginning-search-backward
# bindkey -M vicmd '^n' history-beginning-search-forward

