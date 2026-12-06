local function ctp_flavor()
  -- Over SSH the client's ssh wrapper sends $CATPPUCCIN_FLAVOR, so nvim follows
  -- the terminal it is actually being drawn into rather than the remote box's
  -- own flavor. Unset locally, where the file is authoritative and stays live
  -- across a switch (thememode.sh repaints running instances over their sockets;
  -- an env var read at startup could never do that).
  local env = vim.env.CATPPUCCIN_FLAVOR
  if env and env ~= '' then return vim.trim(env) end
  local ok, lines = pcall(vim.fn.readfile, vim.fn.expand('~/.local/share/nvim/catppuccin-flavor'))
  return (ok and lines and lines[1] and vim.trim(lines[1])) or 'macchiato'
end

return {
  'catppuccin/nvim',
  priority = 10000,
  lazy = false,
  name = 'catppuccin',
  opts = {
    transparent_background = true,
    flavour = ctp_flavor(),
    background = { light = 'latte', dark = 'macchiato' },
    custom_highlights = function ()
      return {
        NormalFloat = { bg = 'NONE' },
        FloatBorder = { bg = 'NONE' },
      }
    end,
    integrations = {
      treesitter = true,
      neotree = true,
      flash = true,
      diffview = false,
      noice = true,
      notify = true,
      fidget = true,
      lualine = {},
      mini = { enabled = true, indentscope_color = '' },
      blink_cmp = { style = 'bordered' },
      blink_indent = true,
      blink_pairs = true,
    },
  },
  config = function (_, opts)
    require('catppuccin').setup(opts)

    vim.cmd.colorscheme('catppuccin-' .. opts.flavour)
  end,
}
