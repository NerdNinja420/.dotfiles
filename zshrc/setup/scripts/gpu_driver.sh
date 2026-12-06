#!/usr/bin/env zsh
# gpu_driver.sh — GPU drivers for the GPU picked at the start of main.sh
#
# Sourced by main.sh (step 3 of 9), which sets $GPU_TYPE (intel | amd | nvidia) in select_gpu(),
# or run on its own as your user with the GPU as the argument: ./gpu_driver.sh intel.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
  GPU_TYPE="${1:?usage: gpu_driver.sh intel|amd|nvidia}"
fi

info "Installing GPU drivers for: $GPU_TYPE"

case "$GPU_TYPE" in
  intel)
    cmd "yay -S intel drivers"
    yay -S --needed --noconfirm \
      xf86-video-intel vulkan-intel lib32-vulkan-intel vulkan-tools \
      libva-intel-driver lib32-libva-intel-driver intel-gpu-tools
    ;;
  amd)
    cmd "yay -S amd drivers"
    yay -S --needed --noconfirm \
      xf86-video-amdgpu vulkan-radeon lib32-vulkan-radeon vulkan-tools \
      opencl-clover-mesa lib32-opencl-clover-mesa mesa lib32-mesa
    ;;
  nvidia)
    warn "Nvidia on Wayland/Hyprland requires nvidia_drm.modeset=1 in kernel params."
    cmd "yay -S nvidia drivers"
    yay -S --needed --noconfirm \
      nvidia nvidia-utils nvidia-settings \
      opencl-nvidia lib32-nvidia-utils vulkan-tools
    ;;
  *)
    err "Unknown GPU_TYPE: $GPU_TYPE"
    exit 1
    ;;
esac

info "GPU drivers installed."
