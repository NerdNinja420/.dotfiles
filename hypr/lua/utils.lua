-- Utility functions for window management, layout control, and system tools.
local Utils = {}

---@type string?
local hostname

---Reads the hostname from /etc/hostname (e.g. 'thinkpad'). Both machines run
---Arch, so this, not the distro, is what tells them apart.
---Cached after the first successful read; nil when the file is unreadable or empty.
function Utils.hostname ()
  if hostname then return hostname end
  local f = io.open('/etc/hostname', 'r')
  if not f then return nil end
  local line = f:read '*l'
  f:close()
  hostname = line and line:match '^%s*(%S+)' or nil
  return hostname
end

-- Tiling unpins a window, and a pypr scratchpad has to be pinned again when it floats back: pypr
-- hides one by toggling its pin off before moving it away, so an unpinned one gets pinned instead
-- and stays on screen.
local pinned_before_tiling = {}

---Toggles floating state of the active window with class-specific sizing.
---When toggling on, resizes and centers the window; kitty gets a smaller size.
---Uses the lua API rather than hyprctl: a bind callback runs on the thread that serves the IPC
---socket, so a hyprctl call from here waits out its 5s timeout and gets nothing back.
function Utils.toggle_floating ()
  local win = hl.get_active_window()
  if not win then return end
  if win.floating then
    pinned_before_tiling[win.address] = win.pinned or nil
    hl.dispatch(hl.dsp.window.float { action = 'toggle' })
    return
  end
  local sizes = { kitty = { 0.50, 0.55 } }
  local sz = sizes[win.initial_class] or { 0.70, 0.70 }
  local mon = win.monitor
  hl.dispatch(hl.dsp.window.float { action = 'toggle' })
  if mon then
    hl.dispatch(hl.dsp.window.resize { x = math.floor(mon.width / mon.scale * sz[1]), y = math.floor(mon.height / mon.scale * sz[2]) })
  end
  hl.dispatch(hl.dsp.window.center())
  if pinned_before_tiling[win.address] then
    pinned_before_tiling[win.address] = nil
    hl.dispatch(hl.dsp.window.pin())
  end
end

---Moves the active window left or right: into the neighbouring column on a scrolling workspace,
---and a plain window move in any other layout.
---@param dir 'left'|'right'
function Utils.move_horizontal (dir)
  local ws = hl.get_active_workspace()
  if ws and ws.tiled_layout == 'scrolling' then
    hl.dispatch(hl.dsp.layout('consume_or_expel ' .. (dir == 'left' and 'prev' or 'next')))
  else
    hl.dispatch(hl.dsp.window.move { direction = dir })
  end
end

---Switches the active workspace between the scrolling and dwindle layouts. Lasts until the next
---config reload, which re-applies workspaces.lua.
function Utils.toggle_layout ()
  local ws = hl.get_active_workspace()
  if not ws then return end
  hl.workspace_rule {
    workspace = ws.name,
    layout = ws.tiled_layout == 'scrolling' and 'dwindle' or 'scrolling',
  }
end

---Toggles the keyboard layout between gallium and us/no.
function Utils.toggle_gallium ()
  local h = io.popen 'hyprctl -j getoption input:kb_layout 2>/dev/null | jq -r .str'
  local current = h:read '*l' or ''
  h:close()
  if current:find 'gallium' then
    os.execute 'hyprctl keyword input:kb_layout "us, no"'
  else
    os.execute 'hyprctl keyword input:kb_layout "gallium"'
  end
end

---Kills waybar and cava then reloads Hyprland for a clean performance restart.
function Utils.performance ()
  hl.exec_cmd 'bash -c "killall waybar 2>/dev/null; killall cava 2>/dev/null; hyprctl reload"'
end

---Picks a color from the screen, copies it to clipboard, and shows a notification with a color swatch.
function Utils.color_picker ()
  local pick = 'color=$(hyprpicker -a)'
  local conv = 'convert -size 48x48 xc:"$color" /tmp/ctp_${color}.png'
  local notif = 'notify-send -i "/tmp/ctp_${color}.png" "$color" "Copied to clipboard"'
  local cmd = ('bash -c \'%s; [ -n "$color" ] && { %s; %s; }\''):format(pick, conv, notif)
  hl.exec_cmd(cmd)
end

return Utils
