-- drawing boxes / freeier navigation
return {
  'jbyuki/venn.nvim',
  ft = 'text',
  config = function ()
    -- To activate or deactivate venn plugin
    local function toggle_venn ()
      local venn_enabled = vim.inspect(vim.b.venn_enabled)
      if venn_enabled == 'nil' then
        vim.b.venn_enabled = true
        print 'Venn is activated!'
        vim.cmd [[setlocal ve=all]]
        vim.api.nvim_buf_set_keymap(0, 'n', 'J', '<C-v>j:VBox<CR>', { noremap = true })
        vim.api.nvim_buf_set_keymap(0, 'n', 'K', '<C-v>k:VBox<CR>', { noremap = true })
        vim.api.nvim_buf_set_keymap(0, 'n', 'L', '<C-v>l:VBox<CR>', { noremap = true })
        vim.api.nvim_buf_set_keymap(0, 'n', 'H', '<C-v>h:VBox<CR>', { noremap = true })
        vim.api.nvim_buf_set_keymap(0, 'v', 'f', ':VBox<CR>', { noremap = true })
      else
        print 'Venn is deactivated!'
        vim.cmd [[setlocal ve=]]
        vim.api.nvim_buf_del_keymap(0, 'n', 'J')
        vim.api.nvim_buf_del_keymap(0, 'n', 'K')
        vim.api.nvim_buf_del_keymap(0, 'n', 'L')
        vim.api.nvim_buf_del_keymap(0, 'n', 'H')
        vim.api.nvim_buf_del_keymap(0, 'v', 'f')
        vim.b.venn_enabled = nil
      end
    end
    vim.api.nvim_create_user_command('ToggleVenn', toggle_venn, {})
    vim.keymap.set('n', '<leader>lV', toggle_venn, { noremap = true, desc = 'Run [V]enn' })
  end,
}
