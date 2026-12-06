-- Autostart services, applications, and the startup sequence on compositor start.
local Vars = require 'lua.vars'
local startup_placed = false

-- "disconnected" contains "connected": compare whole lines
local function hdmi_connected ()
  local h = io.popen 'cat /sys/class/drm/*-HDMI-A-*/status 2>/dev/null'
  if not h then return false end
  for line in h:lines() do
    if line == 'connected' then
      h:close()
      return true
    end
  end
  h:close()
  return false
end

-- 1/2 on eDP-1, 10/11 on HDMI-A-1; the terminal's non-silent rule is what lands focus on it
local function place_startup_apps (ws_term, ws_browser)
  if startup_placed then return end
  startup_placed = true
  hl.exec_cmd('kitty tmux new-session -s default-session', { workspace = ws_term })
  hl.exec_cmd('zen-browser', { workspace = ws_browser .. ' silent' })
end

hl.on('hyprland.start', function ()
  -- local function _installed (bin) return os.execute('command -v ' .. bin .. ' >/dev/null 2>&1') end
  -- Services

  -- user-dirs.dirs and the XDG folders; xdg-user-dirs.service waits for graphical-session-pre.target,
  -- which start-hyprland never reaches
  hl.exec_cmd 'xdg-user-dirs-update'
  hl.exec_cmd 'udiskie'
  hl.exec_cmd 'awww-daemon --format xrgb'
  -- systemd units so they self-restart after resume; swaync's is D-Bus activated, don't race it
  hl.exec_cmd(
    'bash -c "systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP;'
      .. ' systemctl --user start swayosd-server.service swaync.service hypridle.service"'
  )
  hl.exec_cmd 'devify'
  hl.exec_cmd 'wl-paste --watch cliphist store'
  hl.exec_cmd '/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1'
  hl.exec_cmd 'easyeffects --gapplication-service'

  hl.exec_cmd(Vars.PATHS.SCRIPTS .. '/xwayland-pos-fix')
  -- input-remapper: see systemd/user/input-remapper-autoload.service

  hl.exec_cmd(
    'bash -c "sleep 1'
      .. ' && killall -e xdg-desktop-portal-hyprland 2>/dev/null;'
      .. ' killall -e xdg-desktop-portal-wlr 2>/dev/null;'
      .. ' killall xdg-desktop-portal 2>/dev/null;'
      .. ' /usr/lib/xdg-desktop-portal-hyprland &'
      .. ' sleep 2'
      .. ' && /usr/lib/xdg-desktop-portal &"'
  )

  -- Apps

  -- hl.exec_cmd 'spotify'
  -- hl.exec_cmd 'vesktop'
  -- hl.exec_cmd 'thunderbird'
  -- hl.exec_cmd 'obsidian'
  -- hl.exec_cmd 'kitty --class btop btop'
  -- hl.exec_cmd 'kitty --class nvtop nvtop'

  -- Startup sequence

  -- pypr sets the startup wallpaper; it needs awww-daemon's socket first
  hl.exec_cmd(
    'bash -c "until awww query >/dev/null 2>&1; do sleep 0.1; done;'
      .. ' waybar &'
      .. ' '
      .. Vars.PATHS.SCRIPTS
      .. '/wall-theme sync;'
      .. ' pypr --debug /tmp/pypr.log"'
  )

  if hdmi_connected() then
    place_startup_apps('10', '11')
  else
    place_startup_apps('1', '2')
  end
end)

-- HDMI hotplugged before hyprland.start placed anything
hl.on('monitor.added', function (mon)
  if not (mon.name and mon.name:find 'HDMI') then return end
  place_startup_apps('10', '11')
end)
