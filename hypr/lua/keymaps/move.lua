-- Window focus, movement, workspace navigation, monitor switching, and resize submap.
local Vars = require 'lua.vars'
local utils = require 'lua.utils'
local M = Vars.MAINMOD

-- Focus (vim keys)
hl.bind(M .. ' + H', hl.dsp.focus { direction = 'left' })
hl.bind(M .. ' + L', hl.dsp.focus { direction = 'right' })
hl.bind(M .. ' + K', hl.dsp.focus { direction = 'up' })
hl.bind(M .. ' + J', hl.dsp.focus { direction = 'down' })

-- Move windows
hl.bind(M .. ' + SHIFT + H', function () utils.move_horizontal 'left' end)
hl.bind(M .. ' + SHIFT + L', function () utils.move_horizontal 'right' end)
hl.bind(M .. ' + SHIFT + K', hl.dsp.window.move { direction = 'up' })
hl.bind(M .. ' + SHIFT + J', hl.dsp.window.move { direction = 'down' })

-- Split toggle
hl.bind(M .. ' + CTRL + S', hl.dsp.layout 'togglesplit')
hl.bind(M .. ' + S', utils.toggle_layout)

-- Resize submap
hl.bind(M .. ' + R', hl.dsp.submap 'resize')
hl.define_submap('resize', function ()
  hl.bind('L', hl.dsp.window.resize { x = 40, y = 0, relative = true })
  hl.bind('H', hl.dsp.window.resize { x = -40, y = 0, relative = true })
  hl.bind('K', hl.dsp.window.resize { x = 0, y = -40, relative = true })
  hl.bind('J', hl.dsp.window.resize { x = 0, y = 40, relative = true })
  hl.bind('ESCAPE', hl.dsp.submap 'reset')
end)

-- Workspaces: focus and move (relative-to-monitor: r~N)
for i = 1, 9 do
  hl.bind(M .. ' + ' .. i, hl.dsp.focus { workspace = 'r~' .. i })
  hl.bind(M .. ' + SHIFT + ' .. i, hl.dsp.window.move { workspace = 'r~' .. i })
  hl.bind(M .. ' + CTRL + ' .. i, hl.dsp.window.move { workspace = 'r~' .. i, silent = true })
end

-- Workspace scroll with mouse wheel
-- hl.bind(M .. ' + mouse_down', hl.dsp.focus { workspace = 'm-1' })
-- hl.bind(M .. ' + mouse_up', hl.dsp.focus { workspace = 'm+1' })

-- Window scroll with mouse wheel
hl.bind(M .. ' + mouse_down', hl.dsp.focus { direction = 'left' })
hl.bind(M .. ' + mouse_up', hl.dsp.focus { direction = 'right' })

-- Workspace keyboard scroll
hl.bind(M .. ' + CTRL + H', hl.dsp.focus { workspace = 'm-1' })
hl.bind(M .. ' + CTRL + L', hl.dsp.focus { workspace = 'm+1' })

-- Monitor focus
hl.bind(M .. ' + comma', hl.dsp.focus { monitor = '-1' })
hl.bind(M .. ' + period', hl.dsp.focus { monitor = '+1' })

-- Move window to monitor
hl.bind(M .. ' + SHIFT + comma', hl.dsp.window.move { monitor = '+1' })
hl.bind(M .. ' + SHIFT + period', hl.dsp.window.move { monitor = '-1' })

-- Mouse window management
hl.bind(M .. ' + mouse:272', hl.dsp.window.drag(), { mouse = true })
hl.bind(M .. ' + mouse:273', hl.dsp.window.resize(), { mouse = true })
