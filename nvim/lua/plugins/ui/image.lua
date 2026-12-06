return {
  '3rd/image.nvim',
  build = false,
  opts = {
    backend = 'kitty',
    processor = 'magick_cli',
    tmux_show_only_in_active_window = true,
    integrations = { markdown = { enabled = false } },
  },
  config = function (_, opts)
    local image = require 'image'
    image.setup(opts)

    local original_hijack_buffer = image.hijack_buffer
    image.hijack_buffer = function (path, win, buf, options)
      local patched_options = options or {}
      if patched_options.y == nil then patched_options.y = 0 end
      return original_hijack_buffer(path, win, buf, patched_options)
    end
  end,
}
