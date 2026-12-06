#!/usr/bin/env zsh
# main.sh — install and configure this Arch machine from the dotfiles, start to finish
#
# Run as your user from a TTY or terminal: ./main.sh. Safe to re-run; it skips what is already
# done and lists what still failed at the end. Asks for the sudo password once and the GPU.
# Sources the topic scripts next to it in order.
# See ../README.md for what belongs here and ../lessons/reinstall.md for a new machine.

set -euo pipefail

SCRIPT_DIR="${0:A:h}"
LOGGING_SCRIPT="$HOME/.config/zshrc/scripts/logging.sh"

if [[ ! -f "$LOGGING_SCRIPT" ]]; then
  echo "ERROR: logging.sh not found at $LOGGING_SCRIPT" >&2
  exit 1
fi
source "$LOGGING_SCRIPT"

# Values a previous login exported can be stale or wrong for a fresh install (a pre-JDK shell
# set JAVA_HOME to garbage; PICO_SDK_PATH used to point at a manual clone) and break AUR builds
# that read them. Their packages set them properly from the next login.
unset JAVA_HOME PICO_SDK_PATH

# One failed AUR build must not stop the run: everything after it (services, post_install)
# would silently be skipped. What is still missing is listed at the end; re-run to retry.
yay() { command yay "$@" || warn "yay failed (see above); continuing."; }
# Likewise for a service whose package failed to build.
svc() { "$@" || warn "'$*' failed; continuing."; }

# Ask for the password once. Long AUR builds outlast sudo's 5-minute cache, and an unattended
# re-prompt mid-run stalls it (or locks the account after three missed attempts).
keep_sudo_alive() {
  sudo -v
  while kill -0 $$ 2>/dev/null; do sudo -n true; sleep 60; done 2>/dev/null &
}

# ─── Pre-flight ────────────────────────────────────────────────────────────────
preflight() {
  info "Running pre-flight checks..."

  [[ -f /etc/arch-release ]] || { err "Not Arch Linux."; exit 1 }
  [[ $EUID -ne 0 ]] || { err "Do not run as root."; exit 1 }
  ping -c 1 -W 3 archlinux.org &>/dev/null || { err "No internet connection."; exit 1 }

  info "Pre-flight checks passed."
}

# ─── Multilib ──────────────────────────────────────────────────────────────────
enable_multilib() {
  info "Enabling multilib repository..."
  if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
    sudo sed -i '/^#\[multilib\]/{N; s/#\[multilib\]\n#Include/[multilib]\nInclude/}' /etc/pacman.conf
    info "multilib enabled."
  else
    info "multilib already enabled."
  fi
  sudo pacman -Sy --noconfirm
}

# ─── Bootstrap yay ────────────────────────────────────────────────────────────
bootstrap_yay() {
  info "Installing base-devel and git..."
  sudo pacman -S --needed --noconfirm base-devel git

  # rustup before any AUR build: it provides rust/cargo, so makedepends use it instead of
  # pulling in the conflicting `rust` package, which --noconfirm then refuses to replace.
  if pacman -Qdtq rust &>/dev/null; then
    info "Removing orphaned rust (replaced by rustup)..."
    sudo pacman -Rns --noconfirm rust
  fi
  info "Installing rustup..."
  sudo pacman -S --needed --noconfirm rustup
  rustup default stable

  if (( $+commands[yay] )); then   # not `command -v`: the yay() wrapper above would match
    info "yay already installed."
    return
  fi

  info "Building yay from AUR..."
  local tmp
  tmp=$(mktemp -d)
  git clone https://aur.archlinux.org/yay.git "$tmp/yay"
  (cd "$tmp/yay" && makepkg -si --noconfirm)
  rm -rf "$tmp"
  info "yay installed."
}

# ─── GPU selection ─────────────────────────────────────────────────────────────
select_gpu() {
  echo ""
  echo "  1) Intel  (default — current system)"
  echo "  2) AMD"
  echo "  3) Nvidia"
  echo ""
  input "Select GPU [1/2/3] (default: 1):"
  read -r gpu_choice

  case "${gpu_choice:-1}" in
    1) GPU_TYPE="intel"  ;;
    2) GPU_TYPE="amd"    ;;
    3) GPU_TYPE="nvidia" ;;
    *)
      warn "Invalid selection, defaulting to Intel."
      GPU_TYPE="intel"
      ;;
  esac

  info "GPU: $GPU_TYPE"
}

# ─── Install all packages from packages.txt ────────────────────────────────────
install_from_packages() {
  local pkgs=("${(@f)$(awk '{print $1}' "$SCRIPT_DIR/packages.txt")}")
  info "Installing ${#pkgs} packages from packages.txt (--needed skips existing)..."
  cmd "yay -S --needed --noconfirm <packages.txt>"
  yay -S --needed --noconfirm $pkgs
}

# ─── Report what did not install ───────────────────────────────────────────────
report_missing() {
  local want=("${(@f)$(awk '{print $1}' "$SCRIPT_DIR/packages.txt")}")
  local have=("${(@f)$(pacman -Qq)}")
  local missing=(${want:|have})
  if (( ${#missing} )); then
    warn "Not installed: ${missing[*]}"
    warn "Re-run ./main.sh to retry them."
  else
    info "Every package in packages.txt is installed."
  fi
}

# ─── Enable services ───────────────────────────────────────────────────────────
enable_services() {
  info "Enabling system services..."
  cmd "systemctl enable NetworkManager bluetooth cups iwd input-remapper auto-cpufreq linux-modules-cleanup"
  svc sudo systemctl enable --now NetworkManager
  svc sudo systemctl enable --now bluetooth
  svc sudo systemctl enable --now cups
  svc sudo systemctl enable --now iwd
  svc sudo systemctl enable --now input-remapper
  svc sudo systemctl enable --now auto-cpufreq
  svc sudo systemctl enable linux-modules-cleanup

  info "Enabling user services..."
  cmd "systemctl --user enable pipewire gnome-keyring wireplumber lock-media; restart input-remapper-autoload"
  svc systemctl --user enable --now pipewire.socket pipewire-pulse.socket
  # The Secret Service, where glab and VSCodium keep their tokens.
  svc systemctl --user enable --now gnome-keyring-daemon.socket
  svc systemctl --user enable --now wireplumber
  svc systemctl --user enable --now lock-media.service
  # Skipped at login when input-remapper was not installed yet; the daemon is up now.
  svc systemctl --user restart input-remapper-autoload.service

  info "Services enabled."
}

# ─── Own programs (gitignored repos inside this checkout) ───────────────────────
install_own_programs() {
  local repo="${SCRIPT_DIR:h:h:h}"
  info "Installing own programs (elipmoc, navigator, lock-media)..."
  # Private repos: these need the SSH key, which is copied by hand (a secret).
  own() {
    [[ -d "$2/.git" ]] && return
    git clone "git@github.com:NerdNinja420/$1.git" "$2" || { warn "Could not clone $1 (SSH key?)."; return 1 }
  }
  own elipmoc.nvim "$repo/nvim/plugins/elipmoc" || true
  if own ayran "$repo/zshrc/programs/navigator"; then
    cmd "cargo build navigator"
    cargo build --release --manifest-path "$repo/zshrc/programs/navigator/Cargo.toml" || warn "navigator build failed."
  fi
  if own lock-media "$repo/zshrc/programs/lock-media"; then
    cmd "cargo build lock-media; install ~/.local/bin/lock-media"
    cargo build --release --manifest-path "$repo/zshrc/programs/lock-media/Cargo.toml" &&
      install -Dm755 "$repo/zshrc/programs/lock-media/target/release/lock-media" "$HOME/.local/bin/lock-media" ||
      warn "lock-media build failed."
  fi
}

# ─── Post-install ──────────────────────────────────────────────────────────────
post_install() {
  info "Running post-install steps..."

  if [[ ! -d "$HOME/.tmux/plugins/tpm" ]]; then
    info "Cloning TPM (tmux plugin manager)..."
    cmd "git clone tpm"
    git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
  else
    info "TPM already present."
  fi
  info "Installing tmux plugins..."
  cmd "tpm/bin/install_plugins"
  "$HOME/.tmux/plugins/tpm/bin/install_plugins"

  if [[ ! -d "$HOME/.local/share/icons/Catppuccin-SE" ]]; then
    info "Downloading Catppuccin-SE icon theme..."
    cmd "curl catppuccin-SE"
    local tmp
    tmp=$(mktemp -d)
    curl -LJO --output-dir "$tmp" \
      https://github.com/ljmill/catppuccin-icons/releases/download/v0.2.0/Catppuccin-SE.tar.bz2
    tar -xf "$tmp/Catppuccin-SE.tar.bz2" -C "$tmp"
    mkdir -p "$HOME/.local/share/icons/"
    mv "$tmp/Catppuccin-SE" "$HOME/.local/share/icons/"
    rm -rf "$tmp"
    info "Catppuccin-SE installed."
  else
    info "Catppuccin-SE already installed."
  fi

  ln -sfn "${SCRIPT_DIR:h:h:h}/LaTeX/.latexmkrc" "$HOME/.latexmkrc"
  sudo timedatectl set-timezone Europe/Oslo

  # Zen: prefs, styles, window scripts and live theming. The installer resolves
  # everything relative to itself.
  if [[ -x "$SCRIPT_DIR/../../../browser/zen/install" ]]; then
    info "Linking the Zen config..."
    "$SCRIPT_DIR/../../../browser/zen/install" || \
      warn "Zen setup skipped (see message above)."
  fi

  info "Rebuilding font cache..."
  cmd "fc-cache -fv"
  fc-cache -fv

  if [[ "$SHELL" != "$(which zsh)" ]]; then
    info "Setting zsh as default shell..."
    cmd "chsh -s \$(which zsh)"
    chsh -s "$(which zsh)"
  else
    info "zsh is already the default shell."
  fi

  info "Post-install complete."
}

# ─── Main ──────────────────────────────────────────────────────────────────────
main() {
  info "=== Arch Linux Dotfiles Installer ==="
  info "Started at $(date)"

  preflight
  keep_sudo_alive
  enable_multilib
  bootstrap_yay
  select_gpu

  info "--- [1/9] Base system ---"
  source "$SCRIPT_DIR/base_system.sh"

  info "--- [2/9] CLI utilities ---"
  source "$SCRIPT_DIR/cli_util.sh"

  info "--- [3/9] GPU drivers ($GPU_TYPE) ---"
  source "$SCRIPT_DIR/gpu_driver.sh"

  info "--- [4/9] GUI applications ---"
  source "$SCRIPT_DIR/gui_applications.sh"

  info "--- [5/9] Network ---"
  source "$SCRIPT_DIR/network.sh"

  info "--- [6/9] Audio ---"
  source "$SCRIPT_DIR/sound.sh"

  info "--- [7/9] Themes and fonts ---"
  source "$SCRIPT_DIR/theme_font.sh"

  info "--- [8/9] Extras ---"
  source "$SCRIPT_DIR/extra.sh"

  info "--- [9/9] Secure Boot ---"
  source "$SCRIPT_DIR/secure_boot.sh"

  info "--- Installing remaining packages from packages.txt ---"
  install_from_packages

  install_own_programs
  enable_services

  info "--- KVM/libvirt ---"
  source "$SCRIPT_DIR/kvm.sh"

  info "--- Python venvs ---"
  source "$SCRIPT_DIR/python.sh"

  info "--- System config files ---"
  source "$SCRIPT_DIR/system_config.sh"

  info "--- VSCodium ---"
  source "$SCRIPT_DIR/vscodium.sh"

  post_install
  report_missing

  info "=== Installation complete ==="
  warn "Reboot your system, then start Hyprland from a TTY."
}

main "$@"
