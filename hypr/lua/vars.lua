-- Central constants and configuration defaults used throughout the config.
local Vars = {}

Vars.MAINMOD = 'SUPER'

Vars.DEFAULT = {
  BROWSER = 'zen-browser',
  TERMINAL = 'kitty',
  EDITOR = 'kitty nvim',
  ALTER_EDITOR = 'vscodium',
  FILE_MANAGER = 'yazi',
  ALTER_FM = 'nemo',
  NOTETAKING = 'obsidian',
  OFFICE = 'libreoffice',
  LAUNCHER = 'rofi -show drun',
  BAR = 'waybar',
  NOTIF_MENU = 'swaync-client',
}

local home = os.getenv 'HOME'
Vars.PATHS = {
  HYPR = home .. '/.config/hypr',
  SCRIPTS = home .. '/.config/hypr/scripts',
  WALLS = home .. '/.config/hypr/walls',
  ROFI = home .. '/.config/rofi/scripts',
}

return Vars
