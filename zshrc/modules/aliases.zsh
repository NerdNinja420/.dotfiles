# Alias for `ls`
alias ls='eza --long --group --header -a --icons --git --group-directories-first'
alias sl='eza --long --group --header -a --icons --git --group-directories-first'
alias ll='eza -a --icons --group-directories-first'
alias l='eza --icons --long --git --group-directories-first'
alias lt='eza --long --group --header -a --icons --tree --git --group-directories-first'

# Alias for `cd`
alias ..='cd ..'
alias ...='cd ../../'

# Alias for `fzf`
alias f='fzf --preview="bat --color=always {}" --height 40%'
alias fn='f=$(fzf --preview="bat --color=always {}" --height=40%) && [[ -n "$f" && -f "$f" ]] && nvim "$f" '
alias fz='f=$(find . -type f -name "*.pdf" | fzf --height=40%) && [[ -n "$f" && -f "$f" ]] && zathura "$f" > /dev/null 2>&1 &'
alias fv='f=$(find . -type f -name "activate" | fzf --preview="bat --color=always {}" --height=40%) && [[ -n "$f" && -f "$f" ]] && source "$f" && echo "[INFO]: which python: $(which python3)"'
alias fp='f=$(find . -type f -name "*.pdf" | fzf --preview "pdftoppm -png -singlefile -scale-to 1000 {} /tmp/preview 2>/dev/null && kitty +kitten icat --align left /tmp/preview.png") && [[ -n "$f" ]] && zathura "$f" &>/dev/null'
# Aliases for cargo
alias d='cargo clippy'
alias k='cargo run'

# aliases
alias c='clear'
alias ff='fastfetch'
alias e='exit'
alias reload='exec zsh'   # clean full reload: fresh shell, no re-source widget stacking
alias n='nice -n -20 nvim'
alias co='codium ./'
alias lg='lazygit'
alias y='yazi'
alias gs='git status'
alias astro='nvim'
alias gew='gew.sh'
alias tid='~/.local/bin/tty-clock -cbDsS'
alias code='codium --enable-features=UseOzonePlatform,WaylandWindowDecorations --ozone-platform=wayland'
alias catzat='zathura -c ~/.config/catzat'
alias down='cd ~/Downloads/'
alias doc='cd ~/documents'
alias loc='cd ~/.local/'
alias ep='epiq'
# alias get_idf=". $HOME/esp/esp-idf/export.sh"


# function conf() {
#   if [[ -z $1 ]]; then
#     echo "Usage: conf <first-letter>"
#     return 1
#   fi
#
#   local first_letter=$1
#
#   local target_dir
#   target_dir=$(find ~/.config -maxdepth 1 -type d -name "${first_letter}*" | head -n 1)
#
#   if [[ -n $target_dir ]]; then
#     cd "$target_dir" || echo "Failed to navigate to $target_dir"
#   else
#     echo "No directory found in ~/.config starting with '$first_letter'"
#   fi
# }

alias nn='NVIM_APPNAME=Matt-FTW/dotfiles/.config/nvim nvim'

source ~/.config/zshrc/scripts/navigation/conf.sh
source ~/.config/zshrc/scripts/navigation/sch.sh
source ~/.config/zshrc/scripts/navigation/porn.sh

apira() { source "$(command -v apira)" "$@" }
