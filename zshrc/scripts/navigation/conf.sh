source ~/.config/zshrc/scripts/logging.sh

local _NAV=~/.config/zshrc/programs/navigator/target/release/ayran


function conf() {
  local dir
  dir=$($_NAV "$HOME/.config/" "$@") || return 1
  clear && cd "$dir"
  cmd "eza $dir"
  eza --long --header -a --icons --git --group-directories-first --group
}

# function conf() {
#   # if [[ -z $1 ]]; then
#   #   echo "Usage: conf <first-letter>"
#   #   return 1
#   # fi
#
# # Alias for `quick nevigation`
#   case $1 in
#     n) target_dir="$HOME/.config/nvim" ;;
#     t) target_dir="$HOME/.config/tmux" ;;
#     a) target_dir="$HOME/.config/alacritty" ;;
#     k) target_dir="$HOME/.config/kitty" ;;
#     h) target_dir="$HOME/.config/hypr" ;;
#     w) target_dir="$HOME/.config/waybar" ;;
#     z) target_dir="$HOME/.config/zshrc" ;;
#     y) target_dir="$HOME/.config/yazi" ;;
#     o) target_dir="$HOME/.config/ohmyposh" ;;
#     l) target_dir="$HOME/.config/LaTeX" ;;
#     r) target_dir="$HOME/.config/rofi" ;;
#     todo) target_dir="$HOME/.config/todo" ;;
#     *) target_dir="$HOME/.config/" ;;
#       # echo "No matching directory for '$1' in ~/.config"
#       # return 1
#       # ;;
#   esac
#
#   if [[ -d "$target_dir" ]]; then
#     cd "$target_dir" || { echo "Failed to navigate to $target_dir"; return 1; }
#     echo "Now in $(pwd)"
#   else
#     echo "Directory $target_dir not found"
#     return 1
#   fi
# }
