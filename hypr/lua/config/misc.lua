-- General compositor settings: layout, misc flags, XWayland, dwindle, scrolling, and gestures.
hl.config {
  general = {
    allow_tearing = false,
    layout = 'dwindle',
  },
  misc = {
    disable_autoreload = false,
    always_follow_on_dnd = true,
    disable_hyprland_logo = true,
    vrr = 0,
    animate_manual_resizes = true,
    animate_mouse_windowdragging = false,
    enable_swallow = true,
    font_family = 'JetBrainsMono Nerd Font',
    key_press_enables_dpms = true,
    mouse_move_enables_dpms = true,
  },
  xwayland = {
    force_zero_scaling = true,
  },
  dwindle = {
    preserve_split = true,
    force_split = 0,
  },
  scrolling = {
    column_width = 0.90,
    focus_fit_method = 1,
    follow_focus = true,
    fullscreen_on_one_column = true,
    direction = 'right',
    follow_min_visible = 0.9,
  },
}

hl.gesture { fingers = 4, direction = 'left', action = 'workspace', workspace_name = 'r+1' }
hl.gesture { fingers = 4, direction = 'right', action = 'workspace', workspace_name = 'r-1' }
hl.gesture { fingers = 3, direction = 'left', action = 'resize' }
hl.gesture { fingers = 3, direction = 'right', action = 'resize' }
