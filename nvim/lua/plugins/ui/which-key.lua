-- Useful plugin to show you pending keybinds.
return {
  'folke/which-key.nvim',
  event = 'VimEnter',
  -- enabled = false,
  opts = {
    preset = 'classic',
    icons = { mappings = false },
    spec = {
      { '<leader>a', group = '[A]i' },
      { '<leader>d', group = '[D]ebug' },
      { '<leader>g', group = '[G]it & diff' },
      { '<leader>m', group = '[M]arkdown & [M]isc' },
      { '<leader>n', group = '[N]otifications' },
      { '<leader>s', group = '[S]earch' },
      { '<leader>t', group = '[T]abs' },
      { '<leader>k', group = '[K]ompile' },
    },
  },
}
