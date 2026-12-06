-- filesystem like a normal neovim buffer
return {
  'stevearc/oil.nvim',
  dependencies = { 'nvim-tree/nvim-web-devicons' },
  keys = { { '<leader>o', '<cmd>lua require("oil").toggle_float()<CR>', desc = 'Toggle [O]il' } },
  config = function ()
    require('oil').setup {
      keymaps = {
        ['<C-h>'] = false,
        ['<M-h>'] = 'action.select_split',
        ['<ESC>'] = { 'actions.close', mode = 'n' },
        ['<C-p>'] = { 'actions.preview', mode = 'n', opts = { vertical = true } },
      },
      view_options = { show_hidden = true },
      columns = { 'icons', 'permissions', 'size', 'mtime' },
      delete_to_trash = true,
      skip_confirm_for_simple_edits = true,
      preview_split = 'below',
    }

    -- vim.keymap.set('n', '-', ':Oil<CR>', { desc = 'Open parent directory' })
    -- vim.keymap.set('n', '-', require('oil').toggle_float, { desc = 'Toggle Oil' })
    -- vim.keymap.set('n', '<leader>o', require('oil').toggle_float, { desc = 'Toggle Oil' })
  end,
}
