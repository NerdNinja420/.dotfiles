-- Miscellaneous keybindings: window management, screenshots, color picker, and theme selection.
local Vars = require 'lua.vars'
local utils = require 'lua.utils'
local M = Vars.MAINMOD
local S = Vars.PATHS.SCRIPTS
local R = Vars.PATHS.ROFI

-- Window management
-- Not hl.dsp.window.close() directly: the script closes the window *and* kills
-- the tmux session the window was attached to, so closing a terminal stops
-- leaving its session alive and headless.
hl.bind(M .. ' + BACKSPACE', hl.dsp.exec_cmd(S .. '/close-window'))
hl.bind(M .. ' + U', utils.toggle_floating)
hl.bind(M .. ' + P', hl.dsp.window.pseudo())
hl.bind(M .. ' + F', hl.dsp.window.fullscreen(0))

-- Screenshots
hl.bind('CTRL + ESCAPE', hl.dsp.exec_cmd(R .. '/screenshot/screenshot'))
hl.bind('SHIFT + ESCAPE', hl.dsp.exec_cmd(R .. '/screenshot/screenshot --freeze'))

-- Color picker and freeze
hl.bind(M .. ' + INSERT', utils.color_picker)
hl.bind(M .. ' + SHIFT + ESCAPE', hl.dsp.exec_cmd(S .. '/hyprfreeze -a'))

-- Theme picker
hl.bind(M .. ' + CTRL + P', hl.dsp.exec_cmd(R .. '/theme/pick'))
