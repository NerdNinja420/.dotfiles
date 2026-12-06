-- tmux pane navigation and resize; in herdr, custom/herdr.lua maps the same keys
return {
  'aserowy/tmux.nvim',
  config = function ()
    local herdr = require 'custom.herdr'
    require('tmux').setup {
      navigation = { enable_default_keybindings = not herdr.active },
      resize = { enable_default_keybindings = not herdr.active },
      copy_sync = { enable = false },
    }
    if herdr.active then herdr.setup() end
  end,
}
