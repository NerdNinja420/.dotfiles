-- nvim api completion
return {
  'folke/lazydev.nvim',
  event = 'VeryLazy',
  opts = {
    enabled = function (root_dir)
      local function real (path)
        path = vim.fs.normalize(path)
        return vim.uv.fs_realpath(path) or path
      end
      local config, root = real(vim.fn.stdpath 'config'), real(root_dir)
      return root == config or vim.startswith(root, config .. '/')
    end,
    library = {
      'nvim-dap-ui',
      { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
    },
  },
}
