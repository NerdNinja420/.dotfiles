vim.api.nvim_create_autocmd('FileType', {
  desc = 'Start treesitter for the current buffer',
  callback = function (ev) pcall(vim.treesitter.start, ev.buf) end,
})

vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function () vim.hl.hl_op() end,
})

vim.api.nvim_create_autocmd('TermOpen', {
  desc = 'enter insert mode on entering a term buffer',
  callback = function () vim.cmd 'startinsert' end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = '*',
  desc = 'disable auto insert of comment headers on new line',
  callback = function () vim.opt_local.formatoptions:remove { 'c', 'r', 'o' } end,
})

vim.api.nvim_create_autocmd('BufEnter', {
  pattern = '*.csv',
  desc = 'load csvview.lua when entering a *.csv file',
  command = 'CsvViewEnable display_mode=border header_lnum=1',
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'tex', 'svg' },
  desc = 'set inkscape relatet keymaps',
  callback = function ()
    local inkscape = require 'custom.ext.figures'

    vim.keymap.set('v', '<leader>ic', inkscape.create, { noremap = true, desc = '[I]nkscape [C]reate' })
    vim.keymap.set('v', '<leader>io', inkscape.open, { noremap = true, desc = '[I]nkscape [O]pen' })
    vim.keymap.set('v', '<leader>iO', inkscape.open_current, { noremap = true, desc = '[I]nkscape [O]pen Currant' })
  end,
})

vim.api.nvim_create_autocmd({ 'FocusLost' }, {
  desc = 'auto save when leaving a real buffer',
  callback = function ()
    if vim.bo.modifiable and not vim.bo.readonly and vim.bo.buftype == '' then vim.cmd [[wa]] end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'tex',
  desc = 'set tabsize to 2 spaces and use spaces instead of tab chars and set keymaps',
  callback = function ()
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
    vim.opt_local.expandtab = true
    vim.opt_local.textwidth = 110
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'make',
  desc = 'set tabsize to 2 spaces for makefiles',
  callback = function ()
    vim.opt_local.shiftwidth = 2
    vim.opt_local.tabstop = 2
    vim.opt_local.softtabstop = 0
    vim.opt_local.expandtab = false
    vim.cmd 'retab'
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  desc = 'sett buf opts for c files',
  pattern = { 'c', 'cpp' },
  callback = function ()
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
    vim.opt_local.softtabstop = 2
    vim.opt_local.expandtab = true
    vim.opt_local.cindent = true
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  desc = 'Set buffer opts for Java and .project files',
  pattern = { 'java', 'xml' },
  callback = function ()
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
    vim.opt_local.softtabstop = 4
    vim.opt_local.expandtab = true
    vim.cmd 'retab' -- Convert existing tabs to spaces
  end,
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

vim.api.nvim_create_autocmd({ 'FileType', 'WinLeave', 'WinEnter' }, {
  desc = 'disable the dark strip from neo-tree',
  callback = function ()
    if vim.bo.filetype == 'neo-tree' then vim.wo.winhl = 'StatusLine:Normal,StatusLineNC:Normal' end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'qf',
  callback = function ()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
  end,
})
