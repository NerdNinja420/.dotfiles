-- Hyprland Lua config entry point.
local hyprdir = os.getenv 'HOME' .. '/.config/hypr'
package.path = hyprdir .. '/?.lua;' .. hyprdir .. '/?/init.lua;' .. package.path

-- Core
require 'lua.config.monitors'
require 'lua.config.env'
require 'lua.config.misc'
require 'lua.config.input'
require 'lua.config.workspaces'

-- Theme visuals
require 'lua.config.theme.decoration'
require 'lua.config.theme.animations'
require 'lua.config.theme.rules'

-- Keybindings
require 'lua.keymaps.apps'
require 'lua.keymaps.move'
require 'lua.keymaps.system'
require 'lua.keymaps.misc'

-- Plugins
require 'lua.plugins'

-- Machine-specific overrides (after binds so they can override key assignments)
require 'lua.config.machine'

-- Autostart (registers its own hyprland.start callback)
require 'lua.autostart'
