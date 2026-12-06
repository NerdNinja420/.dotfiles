if vim.g.vscode then
  require 'custom.vscode.vscode'
else
  -- Custom
  require 'custom.opts.opts'
  require 'custom.opts.ui'
  require 'custom.keymaps.mapping'
  require 'custom.keymaps.autocmds'
  require 'custom.ext.escape_handler'
  require 'custom.keymaps.lsp'
  require 'custom.ext.window_resize'
  require 'custom.ext.lsp'
  require 'custom.ext.quick'
  -- require 'custom.ext.open_in_firefox'

  -- [[ Install `lazy.nvim` plugin manager ]]
  local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
  if not vim.uv.fs_stat(lazypath) then
    local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
    local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
    if vim.v.shell_error ~= 0 then error('Error cloning lazy.nvim:\n' .. out) end
  end ---@diagnostic disable-next-line: undefined-field
  vim.opt.rtp:prepend(lazypath)

  require('lazy').setup {
    spec = {
      { import = 'plugins' },
      { import = 'plugins.code' },
      { import = 'plugins.editing' },
      { import = 'plugins.git' },
      { import = 'plugins.ui' },
    },
    ui = {
      border = 'rounded',
      backdrop = 30,
      title = 'Lazy.nvim',
    },
    change_detection = { enabled = false },
    performance = {
      cache = { enabled = false },
      reset_packpath = true,
      rtp = { reset = true },
    },
  }

  -- Create Autocmd for opening vim file explorer 'presumably fastest of all of below'
  vim.api.nvim_create_autocmd('VimEnter', {
    callback = function ()
      if vim.fn.argc() == 0 then
        require('telescope.builtin').find_files {
          hidden = true,
          file_ignore_patterns = { '.-_venv/.*', '%.git/.*', 'figures/.*', '__pycache__/.*', '__init__.py' },
        }
        -- vim.cmd [[lua require('telescope.builtin').find_files({ hidden = true, file_ignore_patterns = { ".-_venv/.*", "%.git/.*", "figures/.*", "__pycache__/.*", "__init__.py" }})]]
      end
    end,
  })
end

-- The line beneath this is called `modeline`. See `:help modeline`
-- vim: ts=2 sts=2 sw=2 et
