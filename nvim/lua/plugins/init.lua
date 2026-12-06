return {
  { 'tpope/vim-sleuth', event = 'BufReadPre' }, -- Detect tabstop and shiftwidth automatically
  { 'Bilal2453/luvit-meta', lazy = true },
  { 'nvim-tree/nvim-web-devicons' },
  {
    'kevinhwang91/nvim-bqf',
    ft = 'qf',
    opts = {
      preview = {
        wrap = true,
        winblend = 0,
      },
    },
  }, -- Improves Quickfix window with previews and filtering
  { 'dstein64/vim-startuptime', cmd = 'StartupTime' },
  { 'mfussenegger/nvim-jdtls', dependencies = { 'mfussenegger/nvim-dap' } },
}
