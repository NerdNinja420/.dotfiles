-- vscode-neovim keeps the mode to itself.
vim.api.nvim_create_autocmd('ModeChanged', {
  callback = function ()
    require('vscode').action('lualine.mode', { args = { vim.api.nvim_get_mode().mode } })
  end,
})
