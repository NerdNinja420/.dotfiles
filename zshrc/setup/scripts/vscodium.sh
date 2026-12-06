#!/usr/bin/env zsh
# vscodium.sh — VSCodium's settings, its extensions (Open VSX and the local ones), pet, and the files
# it patches
#
# Sourced by main.sh after the packages are in, or run on its own as your user (needs sudo).
# --local only runs editor/setup.mjs (no sudo), e.g. after a pull.
# Skips everything when VSCodium is not installed. See lessons/vscodium.md.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
  svc() { "$@" || warn "'$*' failed; continuing."; }
  case "${1:-}" in
    '') ;;
    --local) local_only=1 ;;
    *) err "usage: vscodium.sh [--local]"; exit 1 ;;
  esac
fi

# The config lives in editor/, VSCodium's own folder holds only what it keeps for itself (caches,
# storage, history); it reads its settings and keybindings through links.
link_codium_config() {
  local dir="$1" user="$HOME/.config/VSCodium/User" f
  info "Linking VSCodium's settings and keybindings to editor/..."
  mkdir -p "$user"
  for f in settings.json keybindings.json; do
    # VSCodium writes an empty settings.json on its first start; anything else is kept aside
    if [[ -f "$user/$f" && ! -L "$user/$f" ]] && grep -q '[^{}[:space:]]' "$user/$f"; then
      mv "$user/$f" "$user/$f.bak" && warn "Moved the existing $f aside to $f.bak."
    fi
    ln -sfn "$dir/$f" "$user/$f"
  done
}

# editor/setup.mjs builds settings.json and keybindings.json, installs extensions.txt and extensions/,
# and sets up vscodium-extensions-fixup.
install_local_extensions() {
  local dir="$1"
  info "Running editor/setup.mjs..."
  cmd "setup.mjs"
  "$dir/setup.mjs" || warn "editor/setup.mjs failed."
}

# Most of editor/settings.json configures extensions, so without them it looks unapplied.
install_codium_extensions() {
  local dir="$1"
  link_codium_config "$dir"

  install_local_extensions "$dir"

  # Open VSX only has the universal Python extensions, which lack pet, the interpreter locator.
  cmd "cargo install pet (microsoft/python-environment-tools)"
  cargo install --locked --git https://github.com/microsoft/python-environment-tools pet ||
    warn "pet build failed; Python Environments cannot resolve interpreters."

  # Custom UI Style patches VSCodium's own files, so they must be ours, also after an upgrade
  # (pacman hands them back to root; the hook chowns them again).
  local app=/opt/vscodium-bin/resources/app
  if [[ -d "$app" ]]; then
    sudo chown -R "$USER" "$app"
    sed "s|@USER@|$USER|" "${dir:h}/pacman/hooks/90-vscodium-owner.hook" |
      sudo install -Dm644 /dev/stdin /etc/pacman.d/hooks/90-vscodium-owner.hook
  fi

  # After the chown: the fixup patches VSCodium itself, which setup.mjs could not do before it.
  svc systemctl --user start vscodium-extensions-fixup.service
}

if ! command -v codium &>/dev/null; then
  warn "VSCodium is not installed; skipping its extensions."
elif (( ${local_only:-0} )); then
  install_local_extensions "${SCRIPT_DIR:h:h:h}/editor"
else
  install_codium_extensions "${SCRIPT_DIR:h:h:h}/editor"
fi
