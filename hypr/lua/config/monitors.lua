-- Monitor layout configuration with per-machine eDP params and runtime detection.
local utils = require 'lua.utils'
-- Keyed on hostname; any machine not listed gets the 1920x1200 panel's params.
local edp_by_host = {
  default = { mode = '1920x1200@60.00', scale = '1.5', position = '1920x0' },
  thinkpad = { mode = '1366x768@60.00', scale = '1.0', position = '0x0' },
}
local edp = edp_by_host[utils.hostname()] or edp_by_host.default

-- One `hyprctl eval` call applying a single monitor rule. `hyprctl keyword` is
-- rejected outright under the lua config ("keyword can't work with non-legacy
-- parsers. Use eval."), so the rule goes in as lua. The payload uses [[...]]
-- literals so it needs no quotes of its own inside the shell string.
local function mon_cmd (output, mode, position, scale)
  return ([==[hyprctl eval "hl.monitor { output = [[%s]], mode = [[%s]], position = [[%s]], scale = %s }";]==])
    :format(output, mode, position, scale)
end

-- Detect the attached monitors and lay them out accordingly.
--
-- The hyprctl calls run in a detached shell rather than inline. hyprctl talks to
-- the compositor over its IPC socket, and Hyprland services that socket on the
-- same thread that runs these lua callbacks — so calling hyprctl from inside the
-- callback waits for a reply that cannot arrive until the callback returns. Each
-- call sat there for its full 5s timeout and then failed, which stalled the whole
-- startup by ~10s and applied nothing (eDP-1 kept the static position below). In
-- a child process the event loop stays free and the calls land normally.
local last_apply = 0
local function apply_monitors ()
  -- Debounce. Applying a rule can itself emit config events, and this handler is
  -- attached to one of them — a self-retrigger would spin hyprctl forever. At most
  -- one apply per second is plenty; the layout is already correct by then.
  local now = os.time()
  if now == last_apply then return end
  last_apply = now

  hl.exec_cmd(table.concat({
    [[bash -c 'out=$(hyprctl monitors all 2>/dev/null);]],
    [[case "$out" in]],
    [[*3840x2160*)]],
    mon_cmd('HDMI-A-1', '3840x2160@60.00', '0x0', '2.0'),
    mon_cmd('eDP-1', edp.mode, '1920x0', edp.scale),
    [[;;]],
    [[*2560x1440*)]],
    mon_cmd('HDMI-A-1', '2560x1440@60.00', '0x0', '1.6'),
    mon_cmd('eDP-1', edp.mode, '1600x0', edp.scale),
    [[;;]],
    [[*)]],
    mon_cmd('eDP-1', edp.mode, '0x0', edp.scale),
    [[;;]],
    [[esac']],
  }, ' '))
end

-- Static defaults for the initial compositor parse
hl.monitor { output = 'HDMI-A-1', mode = '3840x2160@60.00', position = '0x0', scale = 2.0 }
hl.monitor { output = 'eDP-1', mode = edp.mode, position = edp.position, scale = tonumber(edp.scale) }

hl.on('hyprland.start', apply_monitors)

-- A reload re-executes this file, so the static rules above are re-applied and
-- eDP-1 snaps back to its docked position. Re-detect afterwards so the layout
-- survives — thememode.sh runs `hyprctl reload` on every theme switch.
hl.on('config.reloaded', apply_monitors)

-- Focus the external monitor whenever it is there: on start, and when it shows up (it
-- connects a moment after eDP-1 at boot, and again when the screen is switched back on).
-- Unlocking is handled in scripts/lock. Deferred so it lands after the monitor has its
-- workspace and after the startup terminal has taken focus.
local function focus_external ()
  hl.timer(function ()
    local mon = hl.get_monitor 'HDMI-A-1'
    if mon and mon.enabled then hl.dispatch(hl.dsp.focus { monitor = 'HDMI-A-1' }) end
  end, { timeout = 1000, type = 'oneshot' })
end

hl.on('hyprland.start', focus_external)
hl.on('monitor.added', function (mon)
  if mon.name == 'HDMI-A-1' then focus_external() end
end)
