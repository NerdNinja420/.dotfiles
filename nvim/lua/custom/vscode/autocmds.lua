-- The subset of custom.keymaps.autocmds that makes sense with VSCodium owning
-- the window: no filetype indents (editor setting), no CsvView/neo-tree/qf.

vim.api.nvim_create_autocmd('FileType', {
  desc = 'Start treesitter for the current buffer',
  callback = function (ev) pcall(vim.treesitter.start, ev.buf) end,
})

vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function () vim.hl.hl_op() end,
})

vim.api.nvim_create_autocmd('CmdWinEnter', {
  callback = function (event)
    local keys_to_shadow = { 's', 'S', 'r', 'R', '<c-s>', 'f', 'F', 't', 'T', ';', ',' }
    local modes = { 'n', 'x', 'o' }
    for _, key in ipairs(keys_to_shadow) do
      for _, mode in ipairs(modes) do
        vim.keymap.set(mode, key, '<nop>', { buffer = event.buf, silent = true })
      end
    end
  end,
})
