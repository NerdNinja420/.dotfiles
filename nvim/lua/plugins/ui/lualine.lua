return {
  'nvim-lualine/lualine.nvim',
  dependencies = { 'nvim-tree/nvim-web-devicons', 'catppuccin/nvim' },
  opts = {
    options = {
      theme = 'catppuccin-nvim',
      disabled_filetypes = { 'neo-tree', 'packer', 'NvimTree' },
    },
    sections = {
      lualine_a = { 'mode' },
      lualine_b = { 'branch', 'diff', 'diagnostics' },
      lualine_c = { 'filename' },
      lualine_x = { 'lsp_status' },
      lualine_y = { 'progress' },
      lualine_z = { 'location' },
    },
    extensions = {
      {
        filetypes = {
          'dapui_watches', 'dapui_stacks', 'dapui_breakpoints',
          'dapui_scopes', 'dapui_repl', 'dapui_console', 'dap-repl',
        },
        sections = {
          lualine_c = { 'filename' },
          lualine_x = { 'location' },
        },
        inactive_sections = {
          lualine_c = { 'filename' },
          lualine_x = { 'location' },
        },
      },
    },
  },
}
