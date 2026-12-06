return {
  'MeanderingProgrammer/render-markdown.nvim',
  dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' },
  enabled = false,
  ft = { 'markdown' },
  keys = {
    { '<leader>mm', '<cmd>RenderMarkdown buf_toggle<cr>', ft = 'markdown', desc = 'Toggle [M]arkdown render' },
  },
  ---@module 'render-markdown'
  ---@type render.md.UserConfig
  opts = {
    completions = { blink = { enabled = true } },
    latex = { enabled = false },
  },
}
