-- Window border, blur, shadow, and groupbar visual configuration.
local c = require 'lua.config.theme.theme'

-- Keep hyprlock colors.conf in sync with the active flavor.
do
  local dir = os.getenv 'HOME' .. '/.config/hypr/theme'
  os.execute('mkdir -p ' .. dir)
  local f = io.open(dir .. '/colors.conf', 'w')
  if f then
    f:write('$lavender = rgb(' .. c.lavenderAlpha .. ')\n')
    f:write('$surface0 = rgb(' .. c.surface0Alpha .. ')\n')
    f:write('$text     = rgb(' .. c.textAlpha .. ')\n')
    f:write('$subtext0 = rgb(' .. c.subtext0Alpha .. ')\n')
    f:write('$yellow   = rgb(' .. c.yellowAlpha .. ')\n')
    f:write('$red      = rgb(' .. c.redAlpha .. ')\n')
    f:close()
  end
end

local activeBorder = {
  colors = { 'rgba(' .. c.textAlpha .. 'ee)', 'rgba(' .. c.lavenderAlpha .. '69)' },
  angle = 45,
}
local inactiveBorder = 'rgba(' .. c.lavenderAlpha .. '69)'

hl.config {
  general = {
    border_size = 2,
    gaps_in = 3,
    gaps_out = 10,
    col = {
      active_border = activeBorder,
      inactive_border = inactiveBorder,
      -- pypr's scratchpad rule sets `group deny`; these default to magenta.
      nogroup_border = inactiveBorder,
      nogroup_border_active = activeBorder,
    },
  },
  decoration = {
    rounding = 7,
    active_opacity = 0.92,
    inactive_opacity = 0.90,
    blur = {
      enabled = true,
      size = 5,
      passes = 4,
      ignore_opacity = true,
      new_optimizations = true,
      xray = false,
      noise = 0.0,
      popups = true,
    },
    shadow = {
      enabled = false,
      range = c.flavor == 'latte' and 10 or 30,
      scale = 2,
      render_power = 4,
      color = c.crust,
      color_inactive = c.surface0,
    },
    dim_inactive = false,
    dim_strength = 0.05,
  },
  group = {
    col = {
      border_active = activeBorder,
      border_inactive = inactiveBorder,
      border_locked_active = activeBorder,
      border_locked_inactive = inactiveBorder,
    },
    groupbar = {
      col = {
        active = 'rgba(' .. c.lavenderAlpha .. 'CC)',
        inactive = 'rgba(' .. c.subtext1Alpha .. '99)',
        locked_active = 'rgba(' .. c.maroonAlpha .. 'CC)',
        locked_inactive = 'rgba(' .. c.subtext1Alpha .. '99)',
      },
      font_family = 'JetBrainsMono Nerd Font',
      font_size = 10,
      text_color = c.crust,
      height = 16,
    },
  },
}
