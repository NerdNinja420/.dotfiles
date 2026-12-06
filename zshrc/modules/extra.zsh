bindkey -a -r ':'

# fzf setup
if [[ ! "$PATH" == */home/nerdninja420/.config/fzf/bin* ]]; then
  PATH="${PATH:+${PATH}:}/home/nerdninja420/.config/fzf/bin"
fi
source <(fzf --zsh)

# fnm
FNM_PATH="/home/nerdninja420/.local/share/fnm"
if [ -d "$FNM_PATH" ]; then
  export PATH="/home/nerdninja420/.local/share/fnm:$PATH"
  eval "`fnm env`"
fi
