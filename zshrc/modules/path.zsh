# Path Management Helpers (zsh)

# Generic helper for colon-separated variables
add_to_var() {
  local var_name="$1"
  shift

  for p in "$@"; do
    eval current_value="\$$var_name"

    if [[ -z "$current_value" ]]; then
      eval export $var_name=\"$p\"
    elif [[ ":$current_value:" != *":$p:"* ]]; then
      eval export $var_name=\"$current_value:$p\"
    fi
  done
}

add_to_path()     { add_to_var PATH "$@"; }
add_to_fpath()    { add_to_var FPATH "$@"; }
add_to_manpath()  { add_to_var MANPATH "$@"; }
add_to_infopath() { add_to_var INFOPATH "$@"; }

# PATH
add_to_path \
  "$HOME/.local/bin" \
  "$HOME/.local/share" \
  "$HOME/.cargo/bin" \
  "$HOME/.config/zshrc/scripts" \
  "$HOME/.config/zshrc/scripts/java/" \
  "$HOME/.config/zshrc/scripts/other" \
  "$HOME/.cargo/env" \
  "$HOME/riscv32-esp-elf/bin" \
  "/opt/zig/" \
  "/usr/local/go/bin" \
  "/opt/nvim-linux64/bin" \
  "/usr/local/texlive/2026/bin/x86_64-linux" \
  "/snap/bin" \

# FPATH (zsh completions)
add_to_fpath \
  "$HOME/.config/zshrc/completions/" \
  "$HOME/.zfunc"

# MANPATH (man pages paths)
add_to_manpath \
  "/usr/local/texlive/2026/texmf-dist/doc/man" \
  "/usr/share/man"

# INFOPATH (idk)
add_to_infopath \
  "/usr/local/texlive/2026/texmf-dist/doc/info"

# Environment
export LANG=en_US.UTF-8
# archlinux-java keeps this pointing at the default JDK (archlinux-java set <jdk>)
export JAVA_HOME=/usr/lib/jvm/default
export PATH=$JAVA_HOME/bin:$PATH
export CLAUDE_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/claude"

# Ensure variables are exported
export PATH
export FPATH
export MANPATH
export INFOPATH
