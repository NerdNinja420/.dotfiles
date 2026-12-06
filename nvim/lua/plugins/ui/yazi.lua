-- yazi file manager in a floating terminal
return {
  'mikavilpas/yazi.nvim',
  version = '*',
  event = 'VeryLazy',
  dependencies = { { 'nvim-lua/plenary.nvim', lazy = true } },
  keys = {
    { '<leader>y', '<cmd>Yazi toggle<cr>', mode = { 'n', 'v' }, desc = 'Toggle [Y]azi' },
  },
  ---@type YaziConfig | {}
  opts = {
    open_for_directories = false,
    keymaps = { show_help = '<f1>' },
  },
}
