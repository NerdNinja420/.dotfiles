-- Environment variables for XDG, Qt, Wayland, and theme-derived GTK/cursor settings.
local Theme = require 'lua.config.theme.theme'

-- XDG
hl.env('XDG_CURRENT_DESKTOP', 'Hyprland')
hl.env('XDG_SESSION_TYPE', 'wayland')
hl.env('XDG_SESSION_DESKTOP', 'Hyprland')

-- QT
hl.env('QT_QPA_PLATFORM', 'wayland;xcb')
hl.env('QT_QPA_PLATFORMTHEME', 'qt5ct')
hl.env('QT_WAYLAND_DISABLE_WINDOWDECORATION', '1')
hl.env('QT_AUTO_SCREEN_SCALE_FACTOR', '1')
hl.env('QT_STYLE_OVERRIDE', 'kvantum')

-- Force Wayland
hl.env('GDK_BACKEND', 'wayland,x11,*')
hl.env('SDL_VIDEODRIVER', 'wayland')
hl.env('CLUTTER_BACKEND', 'wayland')
hl.env('ELECTRON_OZONE_PLATFORM_HINT', 'auto')

-- Tearing
hl.env('WLR_DRM_NO_ATOMIC', '0')

-- Cursor sizes
hl.env('XCURSOR_SIZE', '24')
hl.env('HYPRCURSOR_SIZE', '24')
hl.env('_JAVA_AWT_WM_NONREPARENTING', '1')

-- Theme-derived GTK and cursor theme names
hl.env('GTK_THEME', 'catppuccin-' .. Theme.flavor .. '-lavender-standard+default')
hl.env('XCURSOR_THEME', 'catppuccin-' .. Theme.flavor .. '-lavender-cursors')
hl.env('HYPRCURSOR_THEME', 'catppuccin-' .. Theme.flavor .. '-lavender-cursors')
