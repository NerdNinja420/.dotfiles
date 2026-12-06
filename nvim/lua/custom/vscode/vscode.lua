local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then error('Error cloning lazy.nvim:\n' .. out) end
end ---@diagnostic disable-next-line: undefined-field
vim.opt.rtp:prepend(lazypath)

require 'custom.opts.opts'
-- The shared 300ms timeoutlen is for which-key, which takes over a pending <leader> once it
-- times out. There is no which-key here, so a timed-out <leader> would just fire <Space>.
vim.opt.timeout = false
require 'custom.vscode.mapping'
require 'custom.vscode.autocmds'
require 'custom.vscode.nbvim'
require 'custom.vscode.lualine'

-- Only plugins that act on the buffer/motions; anything that draws its own UI
-- (noice, telescope, neo-tree, lualine, ...) has no window to draw in here.
require('lazy').setup {
  require 'plugins.ui.treesitter',
  require 'plugins.editing.flash',
  require 'plugins.editing.textobjects',
  require 'plugins.editing.align',
  require 'plugins.ui.highlight-undo',
  -- conform pulls noice in as a dependency, which must not load under vscode. Its own
  -- <leader>f would replace the one in custom.vscode.mapping, which also handles notebooks.
  vim.tbl_extend('force', require 'plugins.code.conform', { dependencies = {}, keys = {} }),
  { 'matze/vim-move', event = 'BufReadPost' },
  -- Sends its output to a VSCodium terminal on its own.
  require 'plugins.code.elipmoc',
}
