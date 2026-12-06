source ~/.config/zshrc/scripts/logging.sh

local _NAV=~/.config/zshrc/programs/navigator/target/release/ayran

local nav() {
  eza --long --header -a --icons --git --group-directories-first --group
}

function note() {
  local dir
  dir=$($_NAV "$HOME/school/notes" "$@") || return 1
  clear && cd "$dir"
  cmd "eza $dir"
  nav
}

function sprog() {
  local dir
  dir=$($_NAV "$HOME/school/prog" "$@") || return 1
  clear && cd "$dir"
  cmd "eza $dir"
  nav
}

function sproj() {
  local dir
  dir=$($_NAV "$HOME/school/proj" "$@") || return 1
  clear && cd "$dir"
  cmd "eza $dir"
  nav
}
