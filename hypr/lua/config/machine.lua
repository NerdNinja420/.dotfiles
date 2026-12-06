-- Machine-specific config overrides and keybindings applied after base bindings.
local Vars = require 'lua.vars'
local utils = require 'lua.utils'

local M = Vars.MAINMOD

-- ThinkPad L14: small 1366x768 panel, no media keys.
if utils.hostname() == 'thinkpad' then
  hl.config {
    general = {
      gaps_in = 5,
      gaps_out = { top = 4, right = 5, bottom = 5, left = 5 },
    },
    decoration = {
      rounding = 5,
    },
    input = {
      repeat_delay = 200,
    },
  }
  hl.bind(M .. ' + S', hl.dsp.exec_cmd(Vars.PATHS.SCRIPTS .. '/launch-kitmux-ssh.sh'))
  -- Laptop-specific media controls (no dedicated media keys on this machine)
  hl.bind(M .. ' + CTRL + RETURN', hl.dsp.exec_cmd 'playerctl play-pause', { locked = true })
  hl.bind(M .. ' + CTRL + minus', hl.dsp.exec_cmd 'playerctl previous', { locked = true })
  hl.bind(M .. ' + CTRL + equal', hl.dsp.exec_cmd 'playerctl next', { locked = true })
end
