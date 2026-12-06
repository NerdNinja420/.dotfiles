source ~/.config/zshrc/scripts/logging.sh

local _NAV=~/.config/zshrc/programs/navigator/target/release/ayran

local nav() {
  eza --long --header -a --icons --git --group-directories-first --group
}

function elec() {
  local dir
  dir=$($_NAV "$HOME/porn/elec" "$@") || return 1
  clear && cd "$dir"
  cmd "eza $dir"
  nav
}

function prog() {
  local dir
  dir=$($_NAV "$HOME/porn/prog" "$@") || return 1
  clear && cd "$dir"
  cmd "eza $dir"
  nav
}

function proj() {
  local dir
  dir=$($_NAV "$HOME/porn/proj" "$@") || return 1
  clear && cd "$dir"
  cmd "eza $dir"
  nav
}
