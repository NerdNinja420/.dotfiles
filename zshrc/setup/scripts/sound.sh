#!/usr/bin/env zsh
# sound.sh — the PipeWire audio stack and EasyEffects (started by the Hyprland autostart)
#
# Sourced by main.sh (step 6 of 9), or run on its own as your user (needs sudo and yay).
# Services are enabled later by enable_services() in main.sh.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi

info "Installing PipeWire audio stack..."

cmd "yay -S pipewire stack"
yay -S --needed --noconfirm \
  pipewire pipewire-alsa pipewire-pulse pipewire-jack \
  pipewire-audio wireplumber alsa-utils easyeffects

info "Audio stack installed."

# EasyEffects follows the default output and input. Connected headphones become the default output
# (wireplumber.conf.d/52-bluetooth-default.conf), so the effects move with them; a fixed input on
# the headset mic would keep them in the low-quality HSP/HFP profile.
ee_set() {  # ee_set <section> <key> <value>
  local rc="$HOME/.config/easyeffects/db/easyeffectsrc"
  mkdir -p "${rc:h}"
  touch "$rc"
  sed -i "/^$2=/d" "$rc"
  if grep -q "^\[$1\]" "$rc"; then
    sed -i "/^\[$1\]/a $2=$3" "$rc"
  else
    printf '\n[%s]\n%s=%s\n' "$1" "$2" "$3" >>"$rc"
  fi
}
# A running EasyEffects writes its own settings back on exit, so stop it around the edit.
ee_running=0
if pgrep -x easyeffects >/dev/null; then
  ee_running=1
  easyeffects -q
  for _ in {1..20}; do pgrep -x easyeffects >/dev/null || break; sleep 0.5; done
fi
ee_set StreamOutputs useDefaultOutputDevice true
ee_set StreamInputs useDefaultInputDevice true
if (( ee_running )); then
  setsid -f easyeffects --gapplication-service >/dev/null 2>&1
fi
