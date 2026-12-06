-- Run and compile — local plugin, lives in `nvim/plugins/elipmoc` (own git repo)
-- Load triggers come from the plugin's own `lazy.lua`, derived from `opts.keys`.
-- The interpreter the LSP analyses against; calling it directly needs no activation.
local py = function () return require('custom.ext.python').get_python_path() end

return {
  dir = vim.fn.stdpath 'config' .. '/plugins/elipmoc',
  name = 'elipmoc',
  opts = {
    keys = { localleader = '<leader>k' },
    specs = {
      python = {
        cmds = {
          { desc = 'python3 this file', cmd = function () return { py(), '{file}' } end },
          {
            desc = 'python3 detached, GTK backend for plots',
            cmd = function () return 'MPLBACKEND=GTK4Agg ' .. py() .. ' {file} &' end,
          },
        },
      },
    },
  },
}
