Hyprland compositor config written entirely in Lua, with Catppuccin theming and a multi-monitor
setup for both home and portable use.

### structure

```
hyprland.lua          -- entry point, sets package.path and requires all modules
walls/                -- wallpaper images
scripts/              -- shell scripts called from bindings or startup
lua/
  vars.lua            -- MAINMOD, DEFAULT app table, PATHS table
  utils.lua           -- utility functions (toggle_floating, toggle_gallium, performance, color_picker)
  plugins.lua         -- plugin load stubs
  autostart.lua       -- hyprland.start callback: services, apps, startup sequence
  bind/
    apps.lua          -- app launchers, rofi pickers, notifications, pypr scratchpads
    move.lua          -- window focus, movement, workspaces, resize submap, mouse binds
    system.lua        -- audio, brightness, media controls, layout toggles
    misc.lua          -- window management, screenshots, color picker, theme picker
  config/
    monitors.lua      -- static monitor defaults and OS-aware runtime detection
    env.lua           -- XDG, Qt, Wayland, and theme-derived GTK/cursor env vars
    input.lua         -- keyboard, mouse, touchpad, and device config
    workspaces.lua    -- workspace-to-monitor assignments
    misc.lua          -- general flags, xwayland, dwindle, scrolling, gestures
    machine.lua       -- per-machine (hostname) overrides applied after base bindings
    theme/
      theme.lua       -- Catppuccin palette tables and flavor detection
      decoration.lua  -- borders, blur, shadow, and groupbar config
      animations.lua  -- bezier curves and per-leaf animation settings
      rules.lua       -- window rules, workspace rules, animation rules, layer rules
```
