-- System keybindings: audio, brightness, media controls, and layout toggles.
local Vars = require 'lua.vars'
local utils = require 'lua.utils'
local M = Vars.MAINMOD
local home = os.getenv 'HOME'

-- Layout and performance
hl.bind(M .. ' + CTRL + C', utils.toggle_gallium)
hl.bind(M .. ' + SHIFT + V', utils.performance)

-- Audio restart
hl.bind(M .. ' + CTRL + V', hl.dsp.exec_cmd(home .. '/.local/bin/restartAudio'))

-- Mute toggles (scripts also sync the ThinkPad mute/mic-mute LEDs)
local out_mute = hl.dsp.exec_cmd(home .. '/.config/hypr/scripts/mute')
local in_mute = hl.dsp.exec_cmd(home .. '/.config/hypr/scripts/micmute')
hl.bind(M .. ' + CTRL + mouse:280', out_mute, { locked = true })
hl.bind('XF86AudioMute', out_mute, { locked = true })
hl.bind(M .. ' + CTRL + mouse:281', in_mute, { locked = true })
hl.bind('XF86AudioMicMute', in_mute, { locked = true })

-- Media playback
hl.bind('XF86AudioPlay', hl.dsp.exec_cmd 'playerctl play-pause', { locked = true })
hl.bind('XF86AudioPause', hl.dsp.exec_cmd 'playerctl play-pause', { locked = true })
hl.bind(M .. ' + CTRL + mouse:282', hl.dsp.exec_cmd 'playerctl play-pause', { locked = true })
hl.bind('XF86AudioPrev', hl.dsp.exec_cmd 'playerctl previous', { locked = true })
hl.bind(M .. ' + CTRL + mouse:275', hl.dsp.exec_cmd 'playerctl previous', { locked = true })
hl.bind('XF86AudioNext', hl.dsp.exec_cmd 'playerctl next', { locked = true })
hl.bind(M .. ' + CTRL + mouse:276', hl.dsp.exec_cmd 'playerctl next', { locked = true })

-- Volume
hl.bind(
  'XF86AudioRaiseVolume',
  hl.dsp.exec_cmd 'swayosd-client --output-volume +10',
  { locked = true, repeating = true }
)
hl.bind(
  M .. ' + CTRL + plus',
  hl.dsp.exec_cmd 'swayosd-client --output-volume raise',
  { locked = true, repeating = true }
)
hl.bind(
  'XF86AudioLowerVolume',
  hl.dsp.exec_cmd 'swayosd-client --output-volume -10',
  { locked = true, repeating = true }
)
hl.bind(
  M .. ' + CTRL + minus',
  hl.dsp.exec_cmd 'swayosd-client --output-volume lower',
  { locked = true, repeating = true }
)

hl.bind(
  M .. ' + SHIFT + plus',
  hl.dsp.exec_cmd 'swayosd-client --input-volume raise',
  { locked = true, repeating = true }
)
hl.bind(
  M .. ' + SHIFT + minus',
  hl.dsp.exec_cmd 'swayosd-client --input-volume lower',
  { locked = true, repeating = true }
)

-- Brightness: ddcutil for external DDC monitors, swayosd for internal
local br_up = hl.dsp.exec_cmd(home .. '/.config/hypr/scripts/brightness up')
local br_down = hl.dsp.exec_cmd(home .. '/.config/hypr/scripts/brightness down')
hl.bind('XF86MonBrightnessUp', br_up, { locked = true, repeating = true })
hl.bind('XF86MonBrightnessDown', br_down, { locked = true, repeating = true })
